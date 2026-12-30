import WidgetKit
import SwiftUI
import AppIntents

/// Mode stats already resolved for the configured period.
struct WidgetDisplayMode: Identifiable {
    var id: String { tabRaw }
    var tabRaw: String
    var title: String
    var symbol: String
    var colorName: String
    var valueText: String
    var shortValue: String
    var progress: Double
    var goalMet: Bool
    var week: [WidgetDayProgress]
    /// Current-vs-average series for weekly/monthly medium graphs.
    var compare: WidgetCompareSeries?

    init(mode: WidgetModeProgress, period: RunCheckWidgetPeriod) {
        let stats = mode.stats(forPeriodRaw: period.rawValue)
        tabRaw = mode.tabRaw
        title = mode.title
        symbol = mode.symbol
        colorName = mode.colorName
        valueText = stats.valueText
        shortValue = stats.shortValue
        progress = stats.progress
        goalMet = stats.goalMet
        week = mode.week
        switch period {
        case .weekly: compare = mode.weeklyCompare
        case .monthly: compare = mode.monthlyCompare
        case .daily: compare = nil
        }
    }

    /// True when this period’s count is above zero (for list ordering).
    var hasPositiveCount: Bool {
        if progress > 0 { return true }
        // Any non-zero digit, Western or Arabic-Indic, means a positive count.
        if shortValue.contains(where: { ($0.wholeNumberValue ?? 0) > 0 }) {
            return true
        }
        return false
    }
}

struct RunCheckEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let period: RunCheckWidgetPeriod
    let selectedTabRaws: [String]
    /// The step streak, when the widget is set to show it.
    var streak: WidgetStreak? = nil

    /// Days in a row on this entry's date, or nil when not shown or under 2.
    var streakDays: Int? {
        guard let days = streak?.current(on: date), days > 1 else { return nil }
        return days
    }

    var modes: [WidgetDisplayMode] {
        // Non-zero counts first, zeros after — keep relative tab order inside each group.
        snapshot.modes(selectedTabRaws: selectedTabRaws).map {
            WidgetDisplayMode(mode: $0, period: period)
        }
        .sorted { lhs, rhs in
            let leftPositive = lhs.hasPositiveCount
            let rightPositive = rhs.hasPositiveCount
            if leftPositive != rightPositive { return leftPositive && !rightPositive }
            return false
        }
    }
}

struct RunCheckProgressProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> RunCheckEntry {
        RunCheckEntry(
            date: .now,
            snapshot: .placeholder,
            period: .daily,
            selectedTabRaws: ["stepper", "run", "energy"]
        )
    }

    func snapshot(for configuration: RunCheckWidgetIntent, in context: Context) async -> RunCheckEntry {
        entry(for: configuration)
    }

    func timeline(for configuration: RunCheckWidgetIntent, in context: Context) async -> Timeline<RunCheckEntry> {
        let entry = entry(for: configuration)
        let now = Date.now
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: now)
            ?? now.addingTimeInterval(15 * 60)
        let midnight = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        )
        let reload = [next, midnight].compactMap { $0 }.min() ?? next
        return Timeline(entries: [entry], policy: .after(reload))
    }

    private func entry(for configuration: RunCheckWidgetIntent) -> RunCheckEntry {
        let snapshot = WidgetSnapshotStore.load() ?? .placeholder
        return RunCheckEntry(
            date: .now,
            snapshot: snapshot,
            period: configuration.resolvedPeriod,
            selectedTabRaws: configuration.selectedTabRaws,
            streak: configuration.showStreak == true ? snapshot.stepStreak : nil
        )
    }
}

struct RunCheckProgressWidget: Widget {
    let kind = "RunCheckProgressWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: RunCheckWidgetIntent.self,
            provider: RunCheckProgressProvider()
        ) { entry in
            RunCheckWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        // Display name only — do not set `.description` (an empty string still
        // leaves a blank line in Edit Widget).
        .configurationDisplayName("RunCheck")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

struct RunCheckWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: RunCheckEntry

    private var modes: [WidgetDisplayMode] { entry.modes }

    private var deepLink: URL {
        let tabRaw = modes.count == 1 ? modes[0].tabRaw : "summary"
        return RunCheckURL.widgetURL(tabRaw: tabRaw, periodRaw: entry.period.rawValue)
    }

    var body: some View {
        Group {
            if modes.isEmpty {
                emptyState
            } else {
                switch family {
                case .systemSmall:
                    SmallWidgetView(modes: modes, period: entry.period, streakDays: entry.streakDays)
                case .systemMedium:
                    MediumWidgetView(modes: modes, period: entry.period, streakDays: entry.streakDays)
                case .systemLarge:
                    LargeWidgetView(
                        modes: modes,
                        period: entry.period,
                        updatedAt: entry.snapshot.updatedAt,
                        streakDays: entry.streakDays
                    )
                case .accessoryCircular:
                    CircularAccessoryView(mode: modes[0])
                case .accessoryRectangular:
                    RectangularAccessoryView(mode: modes[0], periodTitle: entry.period.title)
                case .accessoryInline:
                    InlineAccessoryView(mode: modes[0])
                default:
                    SmallWidgetView(modes: modes, period: entry.period, streakDays: entry.streakDays)
                }
            }
        }
        .widgetURL(deepLink)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("RunCheck")
                .font(.headline)
            Text("Edit the widget and tick at least one mode.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

extension WidgetSnapshot {
    static let placeholder = WidgetSnapshot(
        updatedAt: .now,
        usesMetric: true,
        enabledTabRaws: ["stepper", "run", "energy"],
        modes: [
            .placeholder(
                tabRaw: "stepper",
                title: String(localized: "Steps"),
                symbol: "shoeprints.fill",
                colorName: "steps",
                daily: .init(valueText: "6,420 of 10,000", shortValue: "6,420", progress: 0.64, goalMet: false),
                weekly: .init(valueText: "42,000 of 70,000", shortValue: "42,000", progress: 0.6, goalMet: false),
                monthly: .init(valueText: "180,000 of 300,000", shortValue: "180,000", progress: 0.6, goalMet: false)
            ),
            .placeholder(
                tabRaw: "run",
                title: String(localized: "Running"),
                symbol: "figure.run",
                colorName: "run",
                daily: .init(valueText: "2.1 of 3 km", shortValue: "2.1", progress: 0.7, goalMet: false),
                weekly: .init(valueText: "9 of 15 km", shortValue: "9", progress: 0.6, goalMet: false),
                monthly: .init(valueText: "40 of 60 km", shortValue: "40", progress: 0.67, goalMet: false)
            ),
            .placeholder(
                tabRaw: "energy",
                title: String(localized: "Energy"),
                symbol: "flame.fill",
                colorName: "energy",
                daily: .init(valueText: "320 of 400", shortValue: "320", progress: 0.8, goalMet: false),
                weekly: .init(valueText: "2,100 of 2,800", shortValue: "2,100", progress: 0.75, goalMet: false),
                monthly: .init(valueText: "9,000 of 12,000", shortValue: "9,000", progress: 0.75, goalMet: false)
            )
        ]
    )
}

private extension WidgetModeProgress {
    static func placeholder(
        tabRaw: String,
        title: String,
        symbol: String,
        colorName: String,
        daily: WidgetPeriodStats,
        weekly: WidgetPeriodStats,
        monthly: WidgetPeriodStats
    ) -> WidgetModeProgress {
        let labels = ["S", "M", "T", "W", "T", "F", "S"]
        let progresses = [0.4, 0.7, 1.0, 0.55, 0.9, 1.0, daily.progress]
        let week = zip(labels, progresses).enumerated().map { index, pair in
            WidgetDayProgress(
                dayKey: "p\(index)",
                weekday: pair.0,
                progress: pair.1,
                goalMet: pair.1 >= 1
            )
        }
        let compare = WidgetCompareSeries(
            current: [0, 0.2, 0.35, 0.5, 0.55, 0.7, weekly.progress],
            average: [0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9],
            currentValue: weekly.progress,
            averageValue: 0.9
        )
        return WidgetModeProgress(
            tabRaw: tabRaw,
            title: title,
            symbol: symbol,
            colorName: colorName,
            daily: daily,
            weekly: weekly,
            monthly: monthly,
            week: week,
            weeklyCompare: compare,
            monthlyCompare: compare
        )
    }
}
