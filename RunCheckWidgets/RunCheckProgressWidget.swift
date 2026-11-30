import WidgetKit
import SwiftUI
import AppIntents

struct RunCheckEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let focus: RunCheckWidgetFocus
}

struct RunCheckProgressProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> RunCheckEntry {
        RunCheckEntry(date: .now, snapshot: .placeholder, focus: .all)
    }

    func snapshot(for configuration: RunCheckWidgetIntent, in context: Context) async -> RunCheckEntry {
        RunCheckEntry(
            date: .now,
            snapshot: WidgetSnapshotStore.load() ?? .placeholder,
            focus: configuration.focus
        )
    }

    func timeline(for configuration: RunCheckWidgetIntent, in context: Context) async -> Timeline<RunCheckEntry> {
        let snapshot = WidgetSnapshotStore.load() ?? .placeholder
        let now = Date.now
        let entry = RunCheckEntry(date: now, snapshot: snapshot, focus: configuration.focus)
        // Ask WidgetKit again soon so Lock Screen / Home stay closer to Health.
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: now)
            ?? now.addingTimeInterval(15 * 60)
        // Also refresh at local midnight so the day rolls over cleanly.
        let midnight = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        )
        let reload = [next, midnight].compactMap { $0 }.min() ?? next
        return Timeline(entries: [entry], policy: .after(reload))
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
        .configurationDisplayName("RunCheck")
        .description("Daily progress for the tabs you enabled. Choose a mode or show all.")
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

    private var modes: [WidgetModeProgress] {
        entry.snapshot.modes(forFocus: entry.focus.tabRaw)
    }

    private var deepLink: URL {
        if entry.focus == .all {
            return RunCheckURL.widgetURL(tabRaw: "summary")
        }
        return RunCheckURL.widgetURL(tabRaw: entry.focus.tabRaw)
    }

    var body: some View {
        Group {
            if modes.isEmpty {
                emptyState
            } else {
                switch family {
                case .systemSmall:
                    SmallWidgetView(mode: modes[0])
                case .systemMedium:
                    MediumWidgetView(modes: modes, focus: entry.focus)
                case .systemLarge:
                    LargeWidgetView(modes: modes, focus: entry.focus, updatedAt: entry.snapshot.updatedAt)
                case .accessoryCircular:
                    CircularAccessoryView(mode: modes[0])
                case .accessoryRectangular:
                    RectangularAccessoryView(mode: modes[0])
                case .accessoryInline:
                    InlineAccessoryView(mode: modes[0])
                default:
                    SmallWidgetView(mode: modes[0])
                }
            }
        }
        .widgetURL(deepLink)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("RunCheck")
                .font(.headline)
            Text("Open the app and choose your tabs.")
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
            WidgetModeProgress(
                tabRaw: "stepper",
                title: "Steps",
                symbol: "shoeprints.fill",
                valueText: "6,420 of 10,000",
                shortValue: "6,420",
                progress: 0.64,
                colorName: "steps",
                goalMet: false,
                week: placeholderWeek(progresses: [0.4, 0.7, 1.0, 0.55, 0.9, 1.0, 0.64], met: [false, false, true, false, false, true, false])
            ),
            WidgetModeProgress(
                tabRaw: "run",
                title: "Running",
                symbol: "figure.run",
                valueText: "2.1 of 3 km",
                shortValue: "2.1",
                progress: 0.7,
                colorName: "run",
                goalMet: false,
                week: placeholderWeek(progresses: [0.2, 0.0, 1.1, 0.5, 0.8, 0.0, 0.7], met: [false, false, true, false, false, false, false])
            ),
            WidgetModeProgress(
                tabRaw: "energy",
                title: "Energy",
                symbol: "flame.fill",
                valueText: "320 of 400",
                shortValue: "320",
                progress: 0.8,
                colorName: "energy",
                goalMet: false,
                week: placeholderWeek(progresses: [0.5, 0.6, 0.9, 1.0, 0.7, 0.85, 0.8], met: [false, false, false, true, false, false, false])
            )
        ]
    )

    private static func placeholderWeek(progresses: [Double], met: [Bool]) -> [WidgetDayProgress] {
        let labels = ["S", "M", "T", "W", "T", "F", "S"]
        return zip(zip(labels, progresses), met).enumerated().map { index, pair in
            let ((label, progress), goalMet) = pair
            return WidgetDayProgress(
                dayKey: "p\(index)",
                weekday: label,
                progress: progress,
                goalMet: goalMet
            )
        }
    }
}
