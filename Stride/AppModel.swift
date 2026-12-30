import Foundation
import WidgetKit

@Observable
@MainActor
final class AppModel {
    /// The one model for the app and for Siri and Shortcuts, which can run
    /// while the app is in the background.
    static let shared = AppModel()

    let health: HealthKitService
    let settings: AppSettings
    let updates = UpdateChecker()
    let reviews = AppReviewPrompt()
    let selection = StatsSelection()
    /// Deep-link tab raw (`summary` or an `ActivityTab.rawValue`) waiting for MainTabView.
    var pendingOpenTabRaw: String?
    /// Year in Review results by year, worked out when opened (issue #34).
    private(set) var yearReviews: [YearInReview.Key: YearInReview] = [:]
    private(set) var loadingYears: Set<YearInReview.Key> = []
    /// True while a year of sessions is read for the personal bests.
    private(set) var isScanningBests = false
    @ObservationIgnored private var lastBestsScan: Date?
    /// Links between sleep and movement over the last weeks (issue #39).
    private(set) var sleepActivityInsights: [SleepActivityInsight] = []
    /// Estimated race times from the last 8 weeks, worked out with the bests.
    private(set) var racePredictions: [RacePrediction] = []
    /// Results of the past races, worked out from Health. A race with nothing
    /// found that day is in `checkedRaces` only.
    private(set) var raceResults: [PastRace.ID: RaceResult] = [:]
    private(set) var checkedRaces: Set<PastRace.ID> = []
    /// What each result was worked out from, so it's only redone on a change.
    @ObservationIgnored private var raceResultKeys: [PastRace.ID: RaceResultKey] = [:]
    /// Half and full marathon runs from the last year, to offer as races.
    private(set) var raceSuggestions: [RaceSuggestions.Suggestion] = []
    /// Weekly Running distance and long run for the Running tab's Week view.
    private(set) var trainingWeeks: [TrainingWeek] = []

    init() {
        let settings = AppSettings()
        let health = HealthKitService()
        self.settings = settings
        self.health = health
    }

    func handleOpenURL(_ url: URL) {
        guard let raw = RunCheckURL.parseTabRaw(url) else { return }
        if let period = StatsPeriod(widgetPeriodRaw: RunCheckURL.parsePeriodRaw(url)) {
            selection.showCurrent(period)
        }
        pendingOpenTabRaw = raw
    }

    func refresh() async {
        await health.refreshToday()
        await health.refreshWeek()
        await refreshBodyMeasurements()
        await health.refreshWorkouts(weightKilograms: settings.weightKilograms)
        await prewarm()
        settings.recordStepStreak(stepStreak)
        if !health.sleepNights.isEmpty {
            settings.recordSleepStreak(sleepStreak)
        }
        publishWidgetSnapshot()
        considerAppReview()
        // A year of history is read on its own, so a refresh isn't held up.
        Task {
            await updateRaces()
            await updateTrainingWeeks()
            await updatePersonalBests()
            await updateSleepActivityInsights()
        }
    }

    // MARK: Highlights (issues #34, #35, #39)

    /// How far back the personal bests look each time; older records are kept.
    static let bestsLookBackYears = 1
    /// How far back sleep and movement are compared.
    static let insightsLookBackDays = 90

    /// Reads the last year of sessions and daily totals and updates the
    /// personal bests. Runs at most once an hour unless `force` is set.
    func updatePersonalBests(force: Bool = false) async {
        guard !isScanningBests, health.isAvailable else { return }
        if !force, let last = lastBestsScan, Date.now.timeIntervalSince(last) < 3600 { return }
        isScanningBests = true
        defer { isScanningBests = false }
        let calendar = Calendar.current
        let start = calendar.date(
            byAdding: .year,
            value: -Self.bestsLookBackYears,
            to: calendar.startOfDay(for: .now)
        ) ?? .now
        let detection = settings.detection
        let months = await health.historyMonths(
            from: start,
            detection: detection,
            weightKilograms: settings.weightKilograms
        )
        let days = await health.historyDays(from: start)
        guard !Task.isCancelled, detection == settings.detection else { return }
        let sessions = months.flatMap(\.listedSessions).filter { $0.start >= start }
        // No data at all (no access, or nothing recorded): keep what's saved.
        guard !sessions.isEmpty || days.contains(where: \.hasActivity) else { return }
        let fresh = PersonalBests.compute(sessions: sessions, days: days)
        settings.personalBests = settings.personalBests.merged(with: fresh, scannedFrom: start)
        racePredictions = RacePredictions.compute(sessions: sessions)
        raceSuggestions = RaceSuggestions.find(sessions: sessions)
        lastBestsScan = .now
    }

    /// Weekly Running distance over the training block, from the same month
    /// history the bests read (past months are cached for the launch).
    func updateTrainingWeeks() async {
        guard health.isAvailable else { return }
        let weeks = TrainingWeeks.weekCount(race: settings.raceGoal)
        let start = TrainingWeeks.firstWeekStart(weeks: weeks)
        let months = await health.historyMonths(
            from: start,
            detection: settings.detection,
            weightKilograms: settings.weightKilograms
        )
        guard !Task.isCancelled else { return }
        trainingWeeks = TrainingWeeks.compute(sessions: months.flatMap(\.allSessions), weeks: weeks)
    }

    /// Saves (or removes) the race and lines its reminders up with it.
    func saveRace(_ race: RaceGoal?) {
        settings.raceGoal = race
        RaceReminders.sync(race, metric: settings.usesMetric)
    }

    // MARK: Races

    private struct RaceResultKey: Equatable {
        let date: Date
        let meters: Double
        let detection: ActivityDetectionSettings
    }

    /// Moves the goal race to the past races once it's been run, then works
    /// out the results that are missing or out of date.
    func updateRaces() async {
        guard health.isAvailable else { return }
        if let goal = settings.raceGoal, goal.daysToGo() <= 0,
           !settings.pastRaces.contains(where: { $0.matches(goal) }) {
            let race = PastRace(goal)
            // On race day itself, wait until the race shows up in Health.
            let isOver = goal.daysToGo() < 0
            var wasRun = isOver
            if !isOver {
                wasRun = await findResult(for: race) != nil
            }
            if wasRun,
               settings.raceGoal == goal,
               !settings.pastRaces.contains(where: { $0.matches(goal) }) {
                settings.savePastRace(race)
            }
        }
        for race in settings.pastRaces {
            let key = RaceResultKey(date: race.date, meters: race.meters, detection: settings.detection)
            // A Watch can take a day or so to hand over its data.
            let isRecent = Date.now.timeIntervalSince(race.date) < 3 * 24 * 3600
            if raceResultKeys[race.id] == key, !isRecent { continue }
            let result = await findResult(for: race)
            guard !Task.isCancelled else { return }
            raceResults[race.id] = result
            // Nothing found may just mean Health isn't allowed yet: look again.
            raceResultKeys[race.id] = result == nil ? nil : key
            checkedRaces.insert(race.id)
        }
    }

    private func findResult(for race: PastRace) async -> RaceResult? {
        let day = await health.raceDay(race.date)
        let detection = settings.detection
        return await Task.detached(priority: .userInitiated) {
            RaceFinder.find(
                meters: race.meters,
                on: race.date,
                bins: day.bins,
                workouts: day.workouts,
                detection: detection
            )
        }.value
    }

    /// The official time when there is one, or the time from Health.
    func finishSeconds(for race: PastRace) -> TimeInterval? {
        race.officialSeconds ?? raceResults[race.id]?.elapsed
    }

    /// True when `race` is the fastest of two or more at its distance.
    func isBestRace(_ race: PastRace) -> Bool {
        let times = settings.pastRaces
            .filter { abs($0.meters - race.meters) < 1 }
            .compactMap { other in finishSeconds(for: other).map { (other.id, $0) } }
        guard times.count > 1 else { return false }
        return times.min { $0.1 < $1.1 }?.0 == race.id
    }

    /// Works out the Year in Review for a year (Gregorian or Hijri) from Health.
    func loadYearInReview(_ key: YearInReview.Key, force: Bool = false) async {
        guard health.isAvailable, !loadingYears.contains(key) else { return }
        guard force || yearReviews[key] == nil else { return }
        loadingYears.insert(key)
        defer { loadingYears.remove(key) }
        let calendar = key.calendar.calendar()
        let range = YearInReview.range(of: key.year, calendar: calendar)
        let months = await health.historyMonths(
            from: range.start,
            to: range.end,
            calendar: calendar,
            detection: settings.detection,
            weightKilograms: settings.weightKilograms
        )
        let days = await health.historyDays(from: range.start)
        let nights = await health.historyNights(from: range.start)
        guard !Task.isCancelled else { return }
        var kindStats: [ActivityKind: ActivityKindStats] = [:]
        for month in months {
            for (kind, stats) in month.byKind {
                kindStats[kind, default: ActivityKindStats()].merge(stats)
            }
        }
        yearReviews[key] = YearInReview.compute(
            year: key.year,
            days: days,
            sessions: months.flatMap(\.listedSessions),
            kindStats: kindStats,
            nights: nights,
            stepGoal: settings.dailyStepGoal,
            sleepGoalHours: settings.sleepGoalHours,
            yearCalendar: key.calendar,
            calendar: calendar
        )
    }

    /// Compares sleep with steps and run speed over the last weeks.
    func updateSleepActivityInsights() async {
        guard health.isAvailable else { return }
        let calendar = Calendar.current
        let start = calendar.date(
            byAdding: .day,
            value: -Self.insightsLookBackDays,
            to: calendar.startOfDay(for: .now)
        ) ?? .now
        let nights = await health.historyNights(from: start)
        guard !nights.isEmpty else {
            sleepActivityInsights = []
            return
        }
        let days = await health.historyDays(from: start)
        let months = await health.historyMonths(
            from: start,
            detection: settings.detection,
            weightKilograms: settings.weightKilograms
        )
        guard !Task.isCancelled else { return }
        sleepActivityInsights = SleepActivityInsights.compute(
            nights: nights,
            days: days,
            sessions: months.flatMap(\.listedSessions).filter { $0.start >= start },
            stepGoal: settings.dailyStepGoal,
            sleepGoalHours: settings.sleepGoalHours
        )
    }

    /// Days in a row at the daily step goal, from the last year of steps.
    var stepStreak: StepStreak {
        StepStreak.compute(
            stepsByDay: Dictionary(
                health.stepHistory.map { ($0.date, $0.steps) },
                uniquingKeysWith: +
            ),
            goal: settings.dailyStepGoal
        )
    }

    /// Nights in a row at the sleep goal, from the nights loaded.
    var sleepStreak: SleepStreak {
        SleepStreak.compute(nights: health.sleepNights, goalHours: settings.sleepGoalHours)
    }

    /// Makes sure Health data is loaded for a Siri or Shortcuts question.
    /// A load from the last two minutes is reused, along with any Week and
    /// Month results already worked out; `ranges` are prepared off the main
    /// thread when they aren't.
    func loadForIntent(_ ranges: [HealthKitService.DateRange]) async {
        let recent = health.statsLoadedAt.map { Date.now.timeIntervalSince($0) < 120 } ?? false
        if !health.hasLoadedStats || !recent {
            await refreshBodyMeasurements()
            await health.refreshToday()
            await health.refreshWorkouts(weightKilograms: settings.weightKilograms)
        }
        await health.prepare(ranges, detection: settings.detection, weightKilograms: settings.weightKilograms)
    }

    /// Reads step length and weight from Health before stats are worked out,
    /// since both change distances and energy (issue #20).
    func refreshBodyMeasurements() async {
        let body = await health.bodyMeasurements()
        settings.applyHealthBody(stepLengthMeters: body.stepLengthMeters, weightKilograms: body.weightKilograms)
    }

    /// Records today's open (once) and asks for a rating when the rules say so.
    func noteAppBecameActive() {
        reviews.recordOpen()
        considerAppReview()
    }

    func noteStatsShared() {
        reviews.recordShare()
        considerAppReview()
    }

    func considerAppReview() {
        reviews.considerPrompt(settings: settings) { [health, settings] day in
            health.stats(
                on: day,
                detection: settings.detection,
                weightKilograms: settings.weightKilograms
            )
        }
    }

    /// Works out this week and month in the background so Week and Month open
    /// without a wait. Called after data loads and after settings that change
    /// the stats (pace, session lengths, body weight).
    func prewarm() async {
        await health.prepare(
            [HealthKitService.weekRange(StatsPeriod.startOfWeek(containing: .now))]
                + HealthKitService.monthRanges(),
            detection: settings.detection,
            weightKilograms: settings.weightKilograms
        )
    }

    /// Health intro finished — still need the mode picker before MainTabView.
    func completeHealthOnboarding() async {
        await health.requestAuthorization()
        settings.hasCompletedOnboarding = true
        // New installs keep Steps as the picker default until they confirm.
        if !settings.hasChosenPreferredTabs, settings.enabledTabs.isEmpty {
            settings.enabledTabs = ActivityTab.defaultEnabled
        }
    }

    func finishModePicker(_ tabs: Set<ActivityTab>) {
        settings.enabledTabs = tabs.isEmpty ? ActivityTab.defaultEnabled : tabs
        settings.hasChosenPreferredTabs = true
        publishWidgetSnapshot()
        WidgetCenter.shared.reloadAllTimelines()
        Task { await refresh() }
    }

    /// Writes daily / weekly / monthly progress into the App Group for widgets.
    func publishWidgetSnapshot() {
        health.withFreshResults { writeWidgetSnapshot() }
    }

    private func writeWidgetSnapshot() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let weekDays: [Date] = (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: -(6 - offset), to: today)
        }
        let weekStart = StatsPeriod.startOfWeek(containing: today)
        let weekRange = HealthKitService.weekRange(weekStart)
        let detection = settings.detection
        let weight = settings.weightKilograms

        let todayBreakdown = health.stats(on: today, detection: detection, weightKilograms: weight)
        let weekBreakdown = health.rangeStats(
            from: weekRange.start,
            to: weekRange.end,
            detection: detection,
            weightKilograms: weight
        )
        let monthBreakdown = health.monthStats(detection: detection, weightKilograms: weight)

        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: today)) ?? today
        let monthDays: [Date] = {
            var days: [Date] = []
            var day = monthStart
            while day <= today {
                days.append(day)
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }
            return days
        }()
        // Previous ~30 days before this month — baseline for monthly avg pace.
        let priorMonthDays: [Date] = (1...30).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: monthStart)
        }.reversed()

        let weekday = DateFormatter()
        weekday.locale = .current
        weekday.setLocalizedDateFormatFromTemplate("EEEEE")
        let dayKey = DateFormatter()
        dayKey.calendar = calendar
        dayKey.locale = Locale(identifier: "en_US_POSIX")
        dayKey.timeZone = calendar.timeZone
        dayKey.dateFormat = "yyyy-MM-dd"

        let weekBreakdowns = Dictionary(uniqueKeysWithValues: weekDays.map { day in
            (day, health.stats(on: day, detection: detection, weightKilograms: weight))
        })
        let monthBreakdowns = Dictionary(uniqueKeysWithValues: monthDays.map { day in
            (day, health.stats(on: day, detection: detection, weightKilograms: weight))
        })
        let priorBreakdowns = Dictionary(uniqueKeysWithValues: priorMonthDays.map { day in
            (day, health.stats(on: day, detection: detection, weightKilograms: weight))
        })

        // Publish every mode so Edit Widget checkboxes always have data.
        let tabs = settings.tabOrder.filter(\.isActivity)
        let modes: [WidgetModeProgress] = tabs.map { tab in
            let dailyRing = SummaryRings.ring(
                for: tab, settings: settings, breakdown: todayBreakdown, goalPeriod: .daily
            )
            let weeklyRing = SummaryRings.ring(
                for: tab, settings: settings, breakdown: weekBreakdown, goalPeriod: .weekly
            )
            let monthlyRing = SummaryRings.ring(
                for: tab, settings: settings, breakdown: monthBreakdown, goalPeriod: .monthly
            )
            let week: [WidgetDayProgress] = weekDays.map { day in
                let breakdown = weekBreakdowns[day] ?? Self.emptyDayBreakdown(on: day)
                let dayRing = SummaryRings.ring(
                    for: tab, settings: settings, breakdown: breakdown, goalPeriod: .daily
                )
                let dayProgress = min(max(dayRing.progress, 0), 1.5)
                return WidgetDayProgress(
                    dayKey: dayKey.string(from: day),
                    weekday: weekday.string(from: day),
                    progress: dayProgress,
                    goalMet: dayProgress >= 1
                )
            }
            let weeklyCompare = Self.compareSeries(
                from: health.comparison(
                    Self.comparisonMetric(for: tab),
                    scope: .week,
                    containing: today,
                    detection: detection,
                    weightKilograms: weight
                )
            )
            let monthAmounts = monthDays.map { day in
                Self.metricAmount(for: tab, breakdown: monthBreakdowns[day] ?? Self.emptyDayBreakdown(on: day))
            }
            let priorAmounts = priorMonthDays.map { day in
                Self.metricAmount(for: tab, breakdown: priorBreakdowns[day] ?? Self.emptyDayBreakdown(on: day))
            }
            let averageDaily: Double = {
                if !priorAmounts.isEmpty {
                    return priorAmounts.reduce(0, +) / Double(priorAmounts.count)
                }
                guard !monthAmounts.isEmpty else { return 0 }
                return monthAmounts.reduce(0, +) / Double(monthAmounts.count)
            }()
            let monthlyCompare = monthAmounts.isEmpty
                ? nil
                : WidgetCompareSeries.cumulative(currentAmounts: monthAmounts, averageDaily: averageDaily)

            return WidgetModeProgress(
                tabRaw: tab.rawValue,
                title: tab.title,
                symbol: tab.symbol,
                colorName: AppSettings.widgetColorName(for: tab),
                daily: Self.periodStats(from: dailyRing),
                weekly: Self.periodStats(from: weeklyRing),
                monthly: Self.periodStats(from: monthlyRing),
                week: week,
                weeklyCompare: weeklyCompare,
                monthlyCompare: monthlyCompare
            )
        }
        // Sleep isn't an activity ring, so it's built from the nights.
        let sleepMode = SleepWidget.mode(
            nights: health.sleepNights,
            goalHours: settings.sleepGoalHours,
            today: today,
            weekStart: weekStart,
            monthStart: monthStart,
            weekDays: weekDays,
            title: ActivityTab.sleep.title,
            symbol: ActivityTab.sleep.symbol,
            weekdayLabel: { weekday.string(from: $0) },
            dayKey: { dayKey.string(from: $0) },
            calendar: calendar
        )
        var streak = stepStreak
        streak.best = settings.bestStepStreak(for: streak)
        let snapshot = WidgetSnapshot(
            updatedAt: .now,
            usesMetric: settings.usesMetric,
            enabledTabRaws: settings.orderedEnabledTabs.map(\.rawValue),
            modes: modes + [sleepMode],
            stepStreak: health.stepHistory.isEmpty ? nil : WidgetStreak(asOf: today, streak: streak)
        )
        WidgetSnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadControls(ofKind: "com.mujassir.runcheck.control.steps")
    }

    private static func periodStats(from ring: SummaryRings.Ring) -> WidgetPeriodStats {
        let progress = min(max(ring.progress, 0), 1.5)
        let short = ring.value
        return WidgetPeriodStats(
            valueText: ring.detail,
            shortValue: short,
            progress: progress,
            goalMet: progress >= 1
        )
    }

    private static func comparisonMetric(for tab: ActivityTab) -> ComparisonMetric {
        switch tab {
        // Sleep and Race have no ring; they never reach here.
        case .stepper, .sleep, .race: .steps
        case .energy: .energy
        case .run: .distance(.run)
        case .jog: .distance(.jog)
        case .walk: .distance(.walk)
        }
    }

    private static func metricAmount(for tab: ActivityTab, breakdown: ActivityStatsBreakdown) -> Double {
        switch tab.focus {
        case .kind(let kind):
            return (breakdown.byKind[kind] ?? ActivityKindStats()).distanceMeters
        case .energy:
            return breakdown.totals.calories
        case .sleep, .race:
            return 0
        case .steps, .summary:
            return Double(breakdown.totals.steps)
        }
    }

    private static func compareSeries(from comparison: PeriodComparison?) -> WidgetCompareSeries? {
        guard let comparison else { return nil }
        return WidgetCompareSeries(
            current: WidgetCompareSeries.downsample(comparison.current, to: 24),
            average: WidgetCompareSeries.downsample(comparison.average, to: 24),
            currentValue: comparison.currentValue,
            averageValue: comparison.averageValue
        )
    }

    private static func emptyDayBreakdown(on day: Date) -> ActivityStatsBreakdown {
        .day(date: day, metrics: .empty(on: day), sessions: [], byKind: [:])
    }
}

/// The Daily / Week / Month choice and the selected day or week, shared by
/// every stats tab so switching tabs keeps the same view.
@Observable
@MainActor
final class StatsSelection {
    var period: StatsPeriod = .daily
    var selectedDay = Calendar.current.startOfDay(for: .now)
    var weekOffset = 0
    var monthOffset = 0
    var selectedWeekStart = StatsPeriod.startOfWeek(containing: .now)
    /// How far the stats page is scrolled, so switching tabs keeps the place
    /// (for example from Energy by day to Steps by day).
    var scrollOffset: CGFloat = 0

    /// Switches to `period` showing today, this week or this month — what a
    /// widget for that period shows — and starts at the top of the page.
    func showCurrent(_ period: StatsPeriod) {
        self.period = period
        selectedDay = Calendar.current.startOfDay(for: .now)
        weekOffset = 0
        monthOffset = 0
        selectedWeekStart = StatsPeriod.startOfWeek(containing: .now)
        scrollOffset = 0
    }
}
