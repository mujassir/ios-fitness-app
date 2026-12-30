import Foundation
import HealthKit
import UIKit

@Observable
@MainActor
final class HealthKitService {
    private let store = HKHealthStore()

    var todaySteps = 0
    var todayDistanceMeters = 0.0
    var todayCalories = 0.0
    var weeklySteps: [DailyStepCount] = []
    /// Steps per day for the last year (oldest first), for the step streak.
    private(set) var stepHistory: [DailyStepCount] = []
    var dailyMetrics: [HealthDaySummary] = []
    /// Nights of sleep keyed by the day they end on.
    private(set) var sleepNights: [Date: SleepNight] = [:]
    private var rawBins: [ActivityBin] = []
    private var rawWorkouts: [HKWorkout] = []

    /// Session detection is the slow part of Week and Month. Results are kept
    /// per date range until Health data is loaded again.
    struct RangeKey: Hashable {
        let start: Date
        let end: Date
        let detection: ActivityDetectionSettings
        let weightKilograms: Double
    }

    @ObservationIgnored private var detectionCache: [RangeKey: ActivityDetectionResult] = [:]
    /// Results from before the last reload. Shown until the fresh ones are
    /// ready, so a reload doesn't swap the stats for a loader.
    @ObservationIgnored private var staleDetectionCache: [RangeKey: ActivityDetectionResult] = [:]
    @ObservationIgnored private var allowsStaleResults = true
    /// Months older than the loaded data, worked out for Personal bests and
    /// the Year in Review. Kept for the launch: past months don't change.
    @ObservationIgnored private var historyCache: [RangeKey: ActivityDetectionResult] = [:]
    @ObservationIgnored private var comparisonCache: [ComparisonKey: (value: PeriodComparison?, madeAt: Date)] = [:]
    @ObservationIgnored private var dataGeneration = 0
    /// Changes when new data loads or a background preparation finishes, so
    /// views waiting on a range check again.
    private(set) var preparedVersion = 0
    var isAuthorized = false
    var isRequesting = false
    var isLoadingStats = false
    var lastError: String?
    /// True once stats have been read from Health at least once this launch.
    private(set) var hasLoadedStats = false
    /// When stats were last read from Health, so Siri and Shortcuts can reuse
    /// a recent load instead of reading everything again.
    @ObservationIgnored private(set) var statsLoadedAt: Date?
    private var loadedFrom: Date = .distantFuture

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    private var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [
            HKQuantityType(.stepCount),
            HKQuantityType(.distanceWalkingRunning),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.walkingSpeed),
            HKQuantityType(.runningSpeed),
            HKObjectType.workoutType()
        ]
        types.insert(HKQuantityType(.appleExerciseTime))
        types.insert(HKCategoryType(.sleepAnalysis))
        // Issue #20: the person's own step length and weight.
        types.insert(HKQuantityType(.walkingStepLength))
        types.insert(HKQuantityType(.bodyMass))
        return types
    }

    init() {
        refreshAuthorizationStatus()
    }

    func requestAuthorization() async {
        guard isAvailable else {
            lastError = String(localized: "Apple Health is not available on this device.")
            isAuthorized = false
            return
        }

        isRequesting = true
        defer { isRequesting = false }

        do {
            try await requestHealthAccess()
            await updateAuthorizationStatus()
            if isAuthorized {
                lastError = nil
            } else {
                lastError = String(localized: "Turn on Steps, Distance, Walking Speed, Running Speed, Energy, and Workouts in Health, then tap Allow.")
                openHealthApp()
            }
        } catch {
            isAuthorized = false
            lastError = readableHealthError(error)
        }
    }

    /// Shows the Health sheet again if any read type is still unanswered
    /// (the sheet was dismissed, or this version reads a new type).
    func requestAuthorizationIfNeeded() async {
        guard isAvailable, !isRequesting else { return }
        await updateAuthorizationStatus()
        guard !isAuthorized else { return }
        await requestAuthorization()
    }

    /// Health returned nothing at all. Because HealthKit hides read denials,
    /// this is the only sign that access was turned off.
    var hasAnyHealthData: Bool {
        todaySteps > 0
            || weeklySteps.contains { $0.steps > 0 }
            || dailyMetrics.contains { $0.hasActivity }
            || !rawBins.isEmpty
            || !rawWorkouts.isEmpty
            || !sleepNights.isEmpty
    }

    /// Access was answered but no data comes back, so access is probably off.
    var accessLikelyMissing: Bool {
        isAvailable && isAuthorized && hasLoadedStats && !isLoadingStats && !hasAnyHealthData
    }

    func refreshAuthorizationStatus() {
        Task { await updateAuthorizationStatus() }
    }

    /// HealthKit never reveals whether read access was granted, so "authorized"
    /// here means the person has already answered the Health permission sheet.
    func updateAuthorizationStatus() async {
        guard isAvailable else {
            isAuthorized = false
            return
        }
        let status = try? await store.statusForAuthorizationRequest(toShare: [], read: readTypes)
        isAuthorized = status == .unnecessary
    }

    private func requestHealthAccess() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.requestAuthorization(toShare: [], read: readTypes) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    func refreshToday() async {
        guard isAvailable else { return }
        let start = Calendar.current.startOfDay(for: .now)
        async let steps = sum(.stepCount, unit: .count(), from: start)
        async let distance = sum(.distanceWalkingRunning, unit: .meter(), from: start)
        async let energy = sum(.activeEnergyBurned, unit: .kilocalorie(), from: start)
        todaySteps = Int(await steps)
        todayDistanceMeters = await distance
        todayCalories = await energy
    }

    /// Days of step totals kept for the streak: a year, plus today.
    static let stepHistoryDays = 366

    func refreshWeek() async {
        guard isAvailable else { return }
        // One daily-total query covers the streak's year and the last week.
        var history = await dailySteps(days: Self.stepHistoryDays)
        #if DEBUG
        // Launch with -RunCheckDemoSteps to see the step streak without data.
        if !history.contains(where: { $0.steps > 0 }),
           ProcessInfo.processInfo.arguments.contains("-RunCheckDemoSteps") {
            history = Self.demoStepHistory()
        }
        if !history.contains(where: { $0.steps > 0 }), DemoActivity.isOn, let first = history.first?.date {
            let end = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)) ?? .now
            history = DemoActivity.days(from: first, to: end).map { DailyStepCount(date: $0.date, steps: $0.steps) }
        }
        #endif
        stepHistory = history
        weeklySteps = Array(history.suffix(7))
    }

    func refreshWorkouts(weightKilograms _: Double = 70, covering: Date? = nil) async {
        guard isAvailable else { return }
        isLoadingStats = true
        defer { isLoadingStats = false }
        // Keep anything already loaded further back (an earlier week or
        // month someone opened), so a reload doesn't drop it.
        let origin = min(
            StatsPeriod.queryOrigin(),
            loadedFrom,
            covering.map { StatsPeriod.startOfWeek(containing: $0) } ?? .distantFuture
        )
        async let samples = fetchWorkouts(from: origin)
        async let days = fetchDailyMetrics(from: origin)
        async let bins = fetchActivityBins(from: origin)
        async let sleep = fetchSleepSamples(from: origin)
        rawWorkouts = await samples
        dailyMetrics = await days
        rawBins = await bins
        applySleep(await sleep, from: origin)
        staleDetectionCache.merge(detectionCache) { _, fresh in fresh }
        detectionCache = [:]
        comparisonCache = [:]
        dataGeneration += 1
        preparedVersion += 1
        loadedFrom = origin
        hasLoadedStats = true
        statsLoadedAt = .now
        if dailyMetrics.contains(where: { $0.hasActivity }) || !rawBins.isEmpty || !rawWorkouts.isEmpty {
            lastError = nil
        }
    }

    func ensureCoverage(of date: Date, weightKilograms: Double) async {
        let needed = StatsPeriod.startOfWeek(containing: date)
        guard needed < loadedFrom else { return }
        await refreshWorkouts(weightKilograms: weightKilograms, covering: needed)
    }

    /// True when Health has any sleep in the last `days` days. Health hides
    /// a turned-off read permission, so no access also comes back false.
    func hasRecentSleep(days: Int = 90) async -> Bool {
        guard isAvailable else { return false }
        if !sleepNights.isEmpty { return true }
        let start = Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .distantPast
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: [])
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKCategoryType(.sleepAnalysis),
                predicate: predicate,
                limit: 1,
                sortDescriptors: nil
            ) { _, samples, _ in
                continuation.resume(returning: !(samples ?? []).isEmpty)
            }
            store.execute(query)
        }
    }

    /// Reads sleep again on its own, when Health reports new sleep.
    func refreshSleep() async {
        guard isAvailable, loadedFrom < .distantFuture else { return }
        applySleep(await fetchSleepSamples(from: loadedFrom), from: loadedFrom)
    }

    private func applySleep(_ samples: [SleepSample], from origin: Date) {
        var samples = samples
        #if DEBUG
        // Launch with -RunCheckDemoSleep to see the Sleep tab without a Watch.
        if samples.isEmpty, ProcessInfo.processInfo.arguments.contains("-RunCheckDemoSleep") {
            samples = SleepNightBuilder.demoSamples(from: origin)
        }
        #endif
        sleepNights = SleepNightBuilder.nights(from: samples)
    }

    /// The night that ends on `date`'s day, if any sleep was recorded.
    func sleepNight(on date: Date) -> SleepNight? {
        sleepNights[Calendar.current.startOfDay(for: date)]
    }

    func metrics(on date: Date) -> HealthDaySummary {
        let calendar = Calendar.current
        return dailyMetrics.first { calendar.isDate($0.date, inSameDayAs: date) }
            ?? HealthDaySummary.empty(on: date)
    }

    func stats(
        on date: Date,
        detection: ActivityDetectionSettings,
        weightKilograms: Double
    ) -> ActivityStatsBreakdown {
        let range = Self.dayRange(date)
        let dayStart = range.start
        let result = detectRange(range, detection: detection, weightKilograms: weightKilograms)
        return .day(
            date: dayStart,
            metrics: metrics(on: dayStart),
            sessions: result.listedSessions,
            byKind: result.byKind
        )
    }

    /// Totals and sessions for the month holding `date` (this month by default).
    func monthStats(
        containing date: Date = .now,
        detection: ActivityDetectionSettings,
        weightKilograms: Double
    ) -> ActivityStatsBreakdown {
        let range = Self.monthRange(containing: date)
        let result = detectRange(range, detection: detection, weightKilograms: weightKilograms)
        return .month(
            sessions: result.listedSessions,
            days: dailyMetrics.filter { $0.date >= range.start && $0.date < range.end },
            byKind: result.byKind
        )
    }

    /// Totals and sessions for [start, end), e.g. one week.
    func rangeStats(
        from start: Date,
        to end: Date,
        detection: ActivityDetectionSettings,
        weightKilograms: Double
    ) -> ActivityStatsBreakdown {
        let result = detectRange((start, end), detection: detection, weightKilograms: weightKilograms)
        return .month(
            sessions: result.listedSessions,
            days: dailyMetrics.filter { $0.date >= start && $0.date < end },
            byKind: result.byKind
        )
    }

    func weekSummaries(
        inMonthOf date: Date = .now,
        detection: ActivityDetectionSettings,
        weightKilograms: Double
    ) -> [WeekSummary] {
        let calendar = StatsPeriod.sundayCalendar
        return StatsPeriod.weekStarts(inMonthOf: date).map { start in
            let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) ?? start.addingTimeInterval(7 * 24 * 3600)
            let days = dailyMetrics.filter { $0.date >= start && $0.date < end }
            let result = detectRange((start, end), detection: detection, weightKilograms: weightKilograms)
            var duration = days.reduce(0.0) { $0 + $1.exerciseSeconds }
            if duration < 1 {
                duration = result.listedSessions.reduce(0) { $0 + $1.duration }
            }
            var kindCounts: [ActivityKind: Int] = [:]
            for session in result.listedSessions {
                kindCounts[session.kind, default: 0] += 1
            }
            return WeekSummary(
                start: start,
                steps: days.reduce(0) { $0 + $1.steps },
                distanceMeters: days.reduce(0) { $0 + $1.distanceMeters },
                calories: days.reduce(0) { $0 + $1.calories },
                duration: duration,
                sessionCount: result.listedSessions.count,
                kindCounts: kindCounts
            )
        }
    }

    typealias DateRange = (start: Date, end: Date)

    static func dayRange(_ date: Date) -> DateRange {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        return (start, calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400))
    }

    /// The month holding `date`. This month stays open-ended so sessions
    /// still in progress count.
    static func monthRange(containing date: Date = .now) -> DateRange {
        let calendar = Calendar.current
        guard let month = calendar.dateInterval(of: .month, for: date) else {
            return (calendar.startOfDay(for: date), .distantFuture)
        }
        let isThisMonth = calendar.isDate(month.start, equalTo: .now, toGranularity: .month)
        return (month.start, isThisMonth ? .distantFuture : month.end)
    }

    static func weekRange(_ start: Date) -> DateRange {
        let end = StatsPeriod.sundayCalendar.date(byAdding: .weekOfYear, value: 1, to: start)
            ?? start.addingTimeInterval(7 * 86_400)
        return (start, end)
    }

    /// Every range the Month view reads: the month and each of its weeks.
    static func monthRanges(containing date: Date = .now) -> [DateRange] {
        [monthRange(containing: date)] + StatsPeriod.weekStarts(inMonthOf: date).map(weekRange)
    }

    // MARK: Period comparison

    private struct ComparisonKey: Hashable {
        let metric: ComparisonMetric
        let scope: PeriodComparison.Scope
        let start: Date
        let detection: ActivityDetectionSettings
        let weightKilograms: Double
    }

    /// Start of the day or week that holds `date`.
    static func comparisonStart(_ scope: PeriodComparison.Scope, containing date: Date) -> Date {
        switch scope {
        case .day: Calendar.current.startOfDay(for: date)
        case .week: StatsPeriod.startOfWeek(containing: date)
        }
    }

    private static func shift(_ start: Date, _ scope: PeriodComparison.Scope, by count: Int) -> Date {
        let calendar = StatsPeriod.sundayCalendar
        let component: Calendar.Component = scope == .day ? .day : .weekOfYear
        return calendar.date(byAdding: component, value: count, to: start)
            ?? start.addingTimeInterval(Double(count) * (scope == .day ? 86_400 : 7 * 86_400))
    }

    /// The day or week plus the earlier ones it's compared with. Sessions for
    /// this range are worked out together, so the stats screen prepares it in
    /// the background.
    static func comparisonRange(_ scope: PeriodComparison.Scope, containing date: Date) -> DateRange {
        let start = comparisonStart(scope, containing: date)
        return (shift(start, scope, by: -scope.previousCount), shift(start, scope, by: 1))
    }

    /// The day or week holding `date` against the average of the days or
    /// weeks before it. Nil when none of the earlier ones are loaded.
    func comparison(
        _ metric: ComparisonMetric,
        scope: PeriodComparison.Scope,
        containing date: Date,
        detection: ActivityDetectionSettings,
        weightKilograms: Double,
        now: Date = .now
    ) -> PeriodComparison? {
        let start = Self.comparisonStart(scope, containing: date)
        let end = Self.shift(start, scope, by: 1)
        let key = ComparisonKey(
            metric: metric,
            scope: scope,
            start: start,
            detection: detection,
            weightKilograms: weightKilograms
        )
        // A finished period never changes; the current one moves with the
        // clock, so it's redone every minute.
        if let cached = comparisonCache[key], end <= now || now.timeIntervalSince(cached.madeAt) < 60 {
            return cached.value
        }

        let previousStarts = (1...scope.previousCount)
            .map { Self.shift(start, scope, by: -$0) }
            .filter { $0 >= loadedFrom }
        var value: PeriodComparison?
        if let earliest = previousStarts.min() {
            let spans = comparisonSpans(metric, from: earliest, to: end, detection: detection, weightKilograms: weightKilograms)
            let count = max(1, Int((end.timeIntervalSince(start) / scope.slotLength).rounded()))
            let slots: (Date) -> [Double] = {
                PeriodComparison.slotTotals(start: $0, slotLength: scope.slotLength, count: count, spans: spans)
            }
            value = PeriodComparison.make(
                scope: scope,
                start: start,
                end: end,
                currentSlots: slots(start),
                previousSlots: previousStarts.map(slots),
                now: now
            )
        }
        comparisonCache[key] = (value, now)
        return value
    }

    /// When each amount happened. Steps and energy come from the minute data,
    /// scaled so each day adds up to that day's Health total (quiet minutes
    /// aren't kept). Distance comes from that kind's sessions.
    private func comparisonSpans(
        _ metric: ComparisonMetric,
        from start: Date,
        to end: Date,
        detection: ActivityDetectionSettings,
        weightKilograms: Double
    ) -> [(start: Date, end: Date, amount: Double)] {
        switch metric {
        case .distance(let kind):
            return detectRange((start, end), detection: detection, weightKilograms: weightKilograms)
                .allSessions
                .filter { $0.kind == kind }
                .map { ($0.start, $0.start.addingTimeInterval($0.duration), $0.distanceMeters) }
        case .steps, .energy:
            let calendar = Calendar.current
            let amount: (ActivityBin) -> Double = metric == .steps ? { $0.steps } : { $0.calories }
            let byDay = Dictionary(
                grouping: rawBins.filter { $0.start >= start && $0.start < end },
                by: { calendar.startOfDay(for: $0.start) }
            )
            var spans: [(start: Date, end: Date, amount: Double)] = []
            var day = calendar.startOfDay(for: start)
            let now = Date.now
            while day < end {
                let next = calendar.date(byAdding: .day, value: 1, to: day) ?? end
                let summary = metrics(on: day)
                let dayTotal = metric == .steps ? Double(summary.steps) : summary.calories
                let bins = byDay[day] ?? []
                let binTotal = bins.reduce(0) { $0 + amount($1) }
                if binTotal > 0 {
                    let scale = dayTotal > 0 ? dayTotal / binTotal : 1
                    spans += bins.map { ($0.start, $0.end, amount($0) * scale) }
                } else if dayTotal > 0 {
                    // No minute data: spread the total evenly over the day.
                    spans.append((day, min(next, max(now, day.addingTimeInterval(60))), dayTotal))
                }
                day = next
            }
            return spans
        }
    }

    private func key(_ range: DateRange, _ detection: ActivityDetectionSettings, _ weight: Double) -> RangeKey {
        RangeKey(start: range.start, end: range.end, detection: detection, weightKilograms: weight)
    }

    private func detectRange(
        _ range: DateRange,
        detection: ActivityDetectionSettings,
        weightKilograms: Double
    ) -> ActivityDetectionResult {
        let key = key(range, detection, weightKilograms)
        if let cached = detectionCache[key] { return cached }
        // Last load's result while `prepare` works out the new one.
        if allowsStaleResults, let stale = staleDetectionCache[key] { return stale }
        let result = ActivitySessionBuilder.detect(
            bins: rawBins.filter { $0.start >= range.start && $0.start < range.end },
            workouts: rawWorkouts.filter { $0.startDate >= range.start && $0.startDate < range.end },
            detection: detection,
            weightKilograms: weightKilograms
        )
        detectionCache[key] = result
        staleDetectionCache[key] = nil
        return result
    }

    /// Runs `body` with only results from the latest load, for things saved
    /// outside the app (the widget snapshot) that must not show old numbers.
    func withFreshResults<T>(_ body: () -> T) -> T {
        allowsStaleResults = false
        defer { allowsStaleResults = true }
        return body()
    }

    /// True when every range has a result to draw at once (possibly from the
    /// last load while `prepare` refreshes it).
    func isPrepared(_ ranges: [DateRange], detection: ActivityDetectionSettings, weightKilograms: Double) -> Bool {
        ranges.allSatisfy {
            let key = key($0, detection, weightKilograms)
            return detectionCache[key] != nil || staleDetectionCache[key] != nil
        }
    }

    /// Works out the given ranges off the main thread so the screen stays
    /// responsive and a loader can show meanwhile.
    func prepare(_ ranges: [DateRange], detection: ActivityDetectionSettings, weightKilograms: Double) async {
        let generation = dataGeneration
        var added = false
        for range in ranges {
            let key = key(range, detection, weightKilograms)
            guard detectionCache[key] == nil else { continue }
            let bins = rawBins.filter { $0.start >= range.start && $0.start < range.end }
            let workouts = rawWorkouts.filter { $0.startDate >= range.start && $0.startDate < range.end }
            let result = await Task.detached(priority: .userInitiated) {
                ActivitySessionBuilder.detect(
                    bins: bins,
                    workouts: workouts,
                    detection: detection,
                    weightKilograms: weightKilograms
                )
            }.value
            // Data reloaded meanwhile: these results are stale.
            guard generation == dataGeneration else { return }
            detectionCache[key] = result
            staleDetectionCache[key] = nil
            added = true
        }
        if added { preparedVersion += 1 }
    }

    func startObserving() async {
        guard isAvailable else { return }
        let stepType = HKQuantityType(.stepCount)
        try? await store.enableBackgroundDelivery(for: stepType, frequency: .hourly)

        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { [weak self] _, completion, _ in
            Task { @MainActor in
                await self?.refreshToday()
                await self?.refreshWeek()
                await self?.refreshWorkouts()
            }
            completion()
        }
        store.execute(query)

        let workoutQuery = HKObserverQuery(sampleType: HKObjectType.workoutType(), predicate: nil) { [weak self] _, completion, _ in
            Task { @MainActor in
                await self?.refreshWorkouts()
            }
            completion()
        }
        store.execute(workoutQuery)

        let sleepQuery = HKObserverQuery(sampleType: HKCategoryType(.sleepAnalysis), predicate: nil) { [weak self] _, completion, _ in
            Task { @MainActor in
                await self?.refreshSleep()
            }
            completion()
        }
        store.execute(sleepQuery)
    }

    func openHealthApp() {
        guard let url = URL(string: "x-apple-health://") else { return }
        UIApplication.shared.open(url)
    }

    private func readableHealthError(_ error: Error) -> String {
        let text = error.localizedDescription
        if text.localizedCaseInsensitiveContains("entitlement") {
            return String(localized: "This install is missing the HealthKit capability. In Xcode choose Signing & Capabilities → + Capability → HealthKit, then run again.")
        }
        return text
    }

    private func fetchWorkouts(from start: Date, to end: Date = .now) async -> [HKWorkout] {
        let predicate = HKQuery.predicateForSamples(
            withStart: start,
            end: end,
            options: .strictStartDate
        )

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
            ) { _, samples, _ in
                continuation.resume(returning: samples as? [HKWorkout] ?? [])
            }
            store.execute(query)
        }
    }

    /// Sleep records from 6 pm the evening before `start`, so the first
    /// night is whole.
    private func fetchSleepSamples(from start: Date, to end: Date = .now) async -> [SleepSample] {
        let calendar = Calendar.current
        let from = calendar.date(
            byAdding: .hour,
            value: SleepNightBuilder.dayBoundaryHour - 24,
            to: calendar.startOfDay(for: start)
        ) ?? start
        let predicate = HKQuery.predicateForSamples(withStart: from, end: end, options: [])

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKCategoryType(.sleepAnalysis),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
            ) { _, samples, _ in
                let result: [SleepSample] = (samples as? [HKCategorySample] ?? []).compactMap { sample in
                    guard let stage = Self.sleepStage(sample.value) else { return nil }
                    let revision = sample.sourceRevision
                    let isWatch = revision.productType?.hasPrefix("Watch") == true
                        || sample.device?.model == "Watch"
                    return SleepSample(
                        start: sample.startDate,
                        end: sample.endDate,
                        stage: stage,
                        source: SleepSource(id: revision.source.bundleIdentifier, isWatch: isWatch)
                    )
                }
                continuation.resume(returning: result)
            }
            store.execute(query)
        }
    }

    nonisolated private static func sleepStage(_ value: Int) -> SleepStage? {
        switch HKCategoryValueSleepAnalysis(rawValue: value) {
        case .inBed: .inBed
        case .awake: .awake
        case .asleepREM: .rem
        case .asleepCore: .core
        case .asleepDeep: .deep
        case .asleepUnspecified: .asleep
        default: nil
        }
    }

    private func fetchDailyMetrics(from start: Date, to limit: Date? = nil) async -> [HealthDaySummary] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let end = limit ?? calendar.date(byAdding: .day, value: 1, to: today) ?? today
        async let steps = dailySums(.stepCount, unit: .count(), from: start, to: end)
        async let distance = dailySums(.distanceWalkingRunning, unit: .meter(), from: start, to: end)
        async let energy = dailySums(.activeEnergyBurned, unit: .kilocalorie(), from: start, to: end)
        async let exercise = dailySums(.appleExerciseTime, unit: .minute(), from: start, to: end)

        let stepMap = await steps
        let distanceMap = await distance
        let energyMap = await energy
        let exerciseMap = await exercise

        var days: [HealthDaySummary] = []
        var cursor = calendar.startOfDay(for: start)
        while cursor < end {
            days.append(
                HealthDaySummary(
                    date: cursor,
                    steps: Int(stepMap[cursor] ?? 0),
                    distanceMeters: distanceMap[cursor] ?? 0,
                    calories: energyMap[cursor] ?? 0,
                    exerciseSeconds: (exerciseMap[cursor] ?? 0) * 60
                )
            )
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        #if DEBUG
        if DemoActivity.isOn, !days.contains(where: \.hasActivity) {
            return DemoActivity.days(from: start, to: end)
        }
        #endif
        return days
    }

    private func fetchActivityBins(from start: Date, to limit: Date? = nil) async -> [ActivityBin] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let end = limit ?? calendar.date(byAdding: .day, value: 1, to: today) ?? Date.now
        let speedUnit = HKUnit.meter().unitDivided(by: .second())

        async let steps = intervalValues(.stepCount, unit: .count(), options: .cumulativeSum, from: start, to: end)
        async let distance = intervalValues(.distanceWalkingRunning, unit: .meter(), options: .cumulativeSum, from: start, to: end)
        async let energy = intervalValues(.activeEnergyBurned, unit: .kilocalorie(), options: .cumulativeSum, from: start, to: end)
        async let walkSpeed = intervalValues(.walkingSpeed, unit: speedUnit, options: .discreteAverage, from: start, to: end)
        async let runSpeed = intervalValues(.runningSpeed, unit: speedUnit, options: .discreteAverage, from: start, to: end)

        let stepMap = await steps
        let distanceMap = await distance
        let energyMap = await energy
        let walkMap = await walkSpeed
        let runMap = await runSpeed

        let starts = Set(stepMap.keys)
            .union(distanceMap.keys)
            .union(energyMap.keys)
            .union(walkMap.keys)
            .union(runMap.keys)

        #if DEBUG
        if starts.isEmpty, DemoActivity.isOn {
            return DemoActivity.bins(from: start, to: end)
        }
        #endif
        return starts.sorted().compactMap { startDate in
            let bin = ActivityBin(
                start: startDate,
                steps: stepMap[startDate] ?? 0,
                distanceMeters: distanceMap[startDate] ?? 0,
                calories: energyMap[startDate] ?? 0,
                speedMetersPerSecond: runMap[startDate] ?? walkMap[startDate]
            )
            return bin.isActive ? bin : nil
        }
    }

    private func intervalValues(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        options: HKStatisticsOptions,
        from start: Date,
        to end: Date
    ) async -> [Date: Double] {
        let type = HKQuantityType(identifier)
        var interval = DateComponents()
        interval.minute = 1
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let calendar = Calendar.current

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsCollectionQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: options,
                anchorDate: calendar.startOfDay(for: start),
                intervalComponents: interval
            )
            query.initialResultsHandler = { _, collection, _ in
                var result: [Date: Double] = [:]
                collection?.enumerateStatistics(from: start, to: end) { statistics, _ in
                    let value: Double
                    if options.contains(.cumulativeSum) {
                        value = statistics.sumQuantity()?.doubleValue(for: unit) ?? 0
                    } else {
                        value = statistics.averageQuantity()?.doubleValue(for: unit) ?? 0
                    }
                    if value > 0 {
                        result[statistics.startDate] = value
                    }
                }
                continuation.resume(returning: result)
            }
            store.execute(query)
        }
    }

    private func dailySums(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        from start: Date,
        to end: Date
    ) async -> [Date: Double] {
        let type = HKQuantityType(identifier)
        var interval = DateComponents()
        interval.day = 1
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let calendar = Calendar.current

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsCollectionQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum,
                anchorDate: calendar.startOfDay(for: start),
                intervalComponents: interval
            )
            query.initialResultsHandler = { _, collection, _ in
                var result: [Date: Double] = [:]
                collection?.enumerateStatistics(from: start, to: end) { statistics, _ in
                    let day = calendar.startOfDay(for: statistics.startDate)
                    result[day] = statistics.sumQuantity()?.doubleValue(for: unit) ?? 0
                }
                continuation.resume(returning: result)
            }
            store.execute(query)
        }
    }

    private func sum(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        from start: Date,
        to end: Date = .now
    ) async -> Double {
        let type = HKQuantityType(identifier)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, _ in
                let value = statistics?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }

    #if DEBUG
    /// A year of made-up daily steps: a 9-day streak running into today
    /// (today not yet met) and a longer best run earlier on.
    static func demoStepHistory(now: Date = .now) -> [DailyStepCount] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        return (0..<stepHistoryDays).reversed().compactMap { daysAgo in
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) else { return nil }
            let steps: Int = switch daysAgo {
            case 0: 6_480
            case 1...9: 10_400 + (daysAgo * 437) % 2_600
            case 10: 3_900
            case 40...55: 11_200 + (daysAgo * 311) % 1_900
            default: daysAgo % 3 == 0 ? 10_900 : 4_000 + (daysAgo * 173) % 5_000
            }
            return DailyStepCount(date: day, steps: steps)
        }
    }
    #endif

    /// Average walking step length over the last 30 days, in meters, and
    /// the latest body weight, in kilograms. Nil when Health has none.
    func bodyMeasurements() async -> (stepLengthMeters: Double?, weightKilograms: Double?) {
        guard isAvailable else { return (nil, nil) }
        let start = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .distantPast
        async let stride = averageStepLength(from: start)
        async let weight = latestValue(.bodyMass, unit: .gramUnit(with: .kilo))
        return (await stride, await weight)
    }

    private func averageStepLength(from start: Date) async -> Double? {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: [])
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: HKQuantityType(.walkingStepLength),
                quantitySamplePredicate: predicate,
                options: .discreteAverage
            ) { _, statistics, _ in
                continuation.resume(returning: statistics?.averageQuantity()?.doubleValue(for: .meter()))
            }
            store.execute(query)
        }
    }

    private func latestValue(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKQuantityType(identifier),
                predicate: nil,
                limit: 1,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
            ) { _, samples, _ in
                let sample = samples?.first as? HKQuantitySample
                continuation.resume(returning: sample?.quantity.doubleValue(for: unit))
            }
            store.execute(query)
        }
    }

    private func dailySteps(days: Int) async -> [DailyStepCount] {
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: .now).addingTimeInterval(24 * 60 * 60)
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: .now)) else {
            return []
        }

        let type = HKQuantityType(.stepCount)
        var interval = DateComponents()
        interval.day = 1
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsCollectionQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum,
                anchorDate: start,
                intervalComponents: interval
            )
            query.initialResultsHandler = { _, collection, _ in
                var result: [DailyStepCount] = []
                collection?.enumerateStatistics(from: start, to: end) { statistics, _ in
                    let steps = Int(statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0)
                    result.append(DailyStepCount(date: statistics.startDate, steps: steps))
                }
                continuation.resume(returning: result.sorted { $0.date < $1.date })
            }
            store.execute(query)
        }
    }
}

// MARK: - History (Personal bests, Year in Review)

extension HealthKitService {
    /// Sessions for each month from the one holding `start` up to now, for
    /// the Personal bests and the Year in Review (issues #34, #35). Months
    /// inside the loaded data reuse its results; older ones are read from
    /// Health one month at a time, worked out off the main thread and kept
    /// for the launch. Stops early, with what it has, when cancelled.
    /// Months follow `calendar`, so a Gregorian year on a Hijri phone is
    /// read in Gregorian months and no month runs past the year's ends.
    func historyMonths(
        from start: Date,
        to end: Date = .now,
        calendar: Calendar = .current,
        detection: ActivityDetectionSettings,
        weightKilograms: Double
    ) async -> [ActivityDetectionResult] {
        guard isAvailable else { return [] }
        guard var month = calendar.dateInterval(of: .month, for: start)?.start else { return [] }
        var results: [ActivityDetectionResult] = []
        while month < min(end, .now), !Task.isCancelled {
            let range: DateRange
            if let interval = calendar.dateInterval(of: .month, for: month) {
                // This month stays open-ended so sessions still in progress count.
                range = (interval.start, interval.end > .now ? .distantFuture : interval.end)
            } else {
                range = Self.monthRange(containing: month)
            }
            if hasLoadedStats, range.start >= loadedFrom {
                await prepare([range], detection: detection, weightKilograms: weightKilograms)
                results.append(detectRange(range, detection: detection, weightKilograms: weightKilograms))
            } else {
                let key = key(range, detection, weightKilograms)
                if let cached = historyCache[key] {
                    results.append(cached)
                } else {
                    // This month's range is open-ended; Health is read up to tomorrow.
                    let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)) ?? .now
                    let end = min(range.end, tomorrow)
                    async let bins = fetchActivityBins(from: range.start, to: end)
                    async let workouts = fetchWorkouts(from: range.start, to: min(end, .now))
                    let monthBins = await bins
                    let monthWorkouts = await workouts
                    let result = await Task.detached(priority: .utility) {
                        ActivitySessionBuilder.detect(
                            bins: monthBins,
                            workouts: monthWorkouts,
                            detection: detection,
                            weightKilograms: weightKilograms
                        )
                    }.value
                    // This month's data still changes, so only past months are kept.
                    if range.end <= calendar.startOfDay(for: .now) {
                        historyCache[key] = result
                    }
                    results.append(result)
                }
            }
            guard let next = calendar.date(byAdding: .month, value: 1, to: month) else { break }
            month = next
        }
        return results
    }

    /// One-minute movement and recorded runs and walks for a race day, read
    /// from Health. Goes on to 6 am, for races that finish after midnight.
    func raceDay(_ date: Date) async -> (bins: [ActivityBin], workouts: [RaceWindow]) {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard isAvailable, start <= .now else { return ([], []) }
        let nextDay = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(24 * 3600)
        let end = min(nextDay.addingTimeInterval(6 * 3600), .now)
        async let bins = fetchActivityBins(from: start, to: end)
        async let workouts = fetchWorkouts(from: start, to: end)
        let windows = await workouts
            .filter { [.running, .walking, .hiking, .trackAndField].contains($0.workoutActivityType) }
            .map { RaceWindow(start: $0.startDate, end: $0.endDate) }
        return (await bins, windows)
    }

    /// Daily totals from `start` to today: the loaded days, plus earlier ones
    /// read from Health.
    func historyDays(from start: Date) async -> [HealthDaySummary] {
        guard isAvailable else { return [] }
        let day = Calendar.current.startOfDay(for: start)
        guard hasLoadedStats, !dailyMetrics.isEmpty else {
            return await fetchDailyMetrics(from: day)
        }
        let loadedStart = dailyMetrics.map(\.date).min() ?? loadedFrom
        if day >= loadedStart {
            return dailyMetrics.filter { $0.date >= day }
        }
        let earlier = await fetchDailyMetrics(from: day, to: loadedStart)
        return earlier + dailyMetrics
    }

    /// Nights of sleep ending from `start` to today, keyed by that day.
    func historyNights(from start: Date) async -> [Date: SleepNight] {
        guard isAvailable else { return [:] }
        let day = Calendar.current.startOfDay(for: start)
        if hasLoadedStats, day >= loadedFrom {
            return sleepNights.filter { $0.key >= day }
        }
        var samples = await fetchSleepSamples(from: day)
        #if DEBUG
        if samples.isEmpty, ProcessInfo.processInfo.arguments.contains("-RunCheckDemoSleep") {
            samples = SleepNightBuilder.demoSamples(from: day)
        }
        #endif
        return SleepNightBuilder.nights(from: samples).filter { $0.key >= day }
    }
}

enum HealthKitServiceError: LocalizedError {
    case saveFailed

    var errorDescription: String? {
        String(localized: "Could not save this workout to Apple Health.")
    }
}
