import Foundation
import WidgetKit

@Observable
@MainActor
final class AppModel {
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
        pendingOpenTabRaw = raw
    }

    func refresh() async {
        await health.refreshToday()
        await health.refreshWeek()
        await health.refreshWorkouts(weightKilograms: settings.weightKilograms)
        await prewarm()
        publishWidgetSnapshot()
        considerAppReview()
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

    /// Writes daily progress for enabled tabs into the App Group for widgets.
    func publishWidgetSnapshot() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let weekDays: [Date] = (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: -(6 - offset), to: today)
        }
        let tabs = settings.orderedEnabledTabs
        let weekday = DateFormatter()
        weekday.locale = .current
        weekday.setLocalizedDateFormatFromTemplate("EEEEE")
        let dayKey = DateFormatter()
        dayKey.calendar = calendar
        dayKey.locale = Locale(identifier: "en_US_POSIX")
        dayKey.timeZone = calendar.timeZone
        dayKey.dateFormat = "yyyy-MM-dd"

        let modes: [WidgetModeProgress] = tabs.map { tab in
            let todayBreakdown = health.stats(
                on: today,
                detection: settings.detection,
                weightKilograms: settings.weightKilograms
            )
            let ring = SummaryRings.ring(
                for: tab,
                settings: settings,
                breakdown: todayBreakdown,
                goalPeriod: .daily
            )
            let progress = min(max(ring.progress, 0), 1.5)
            let week: [WidgetDayProgress] = weekDays.map { day in
                let breakdown = health.stats(
                    on: day,
                    detection: settings.detection,
                    weightKilograms: settings.weightKilograms
                )
                let dayRing = SummaryRings.ring(
                    for: tab,
                    settings: settings,
                    breakdown: breakdown,
                    goalPeriod: .daily
                )
                let dayProgress = min(max(dayRing.progress, 0), 1.5)
                return WidgetDayProgress(
                    dayKey: dayKey.string(from: day),
                    weekday: weekday.string(from: day),
                    progress: dayProgress,
                    goalMet: dayProgress >= 1
                )
            }
            let short = ring.detail.split(separator: " of ").first.map(String.init) ?? ring.detail
            return WidgetModeProgress(
                tabRaw: tab.rawValue,
                title: tab.title,
                symbol: tab.symbol,
                valueText: ring.detail,
                shortValue: short,
                progress: progress,
                colorName: AppSettings.widgetColorName(for: tab),
                goalMet: progress >= 1,
                week: week
            )
        }
        let snapshot = WidgetSnapshot(
            updatedAt: .now,
            usesMetric: settings.usesMetric,
            enabledTabRaws: tabs.map(\.rawValue),
            modes: modes
        )
        WidgetSnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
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
}
