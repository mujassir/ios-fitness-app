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
        // Sleep has no widget; it never reaches here.
        case .stepper, .sleep: .steps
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
        case .sleep:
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
