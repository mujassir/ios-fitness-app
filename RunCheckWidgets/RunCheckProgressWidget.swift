import WidgetKit
import SwiftUI

struct RunCheckProgressProvider: TimelineProvider {
    func placeholder(in context: Context) -> RunCheckEntry {
        RunCheckEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (RunCheckEntry) -> Void) {
        completion(RunCheckEntry(date: .now, snapshot: WidgetSnapshotStore.load() ?? .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RunCheckEntry>) -> Void) {
        let snapshot = WidgetSnapshotStore.load() ?? .placeholder
        let entry = RunCheckEntry(date: .now, snapshot: snapshot)
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct RunCheckEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct RunCheckProgressWidget: Widget {
    let kind = "RunCheckProgressWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RunCheckProgressProvider()) { entry in
            RunCheckWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("RunCheck")
        .description("Daily progress for the tabs you enabled.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct RunCheckWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: RunCheckEntry

    var body: some View {
        let modes = entry.snapshot.modes
        if modes.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("RunCheck")
                    .font(.headline)
                Text("Open the app and choose your tabs.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else if family == .systemSmall {
            let mode = modes.first(where: { $0.tabRaw == "stepper" }) ?? modes[0]
            smallMode(mode)
        } else {
            mediumModes(Array(modes.prefix(3)))
        }
    }

    private func smallMode(_ mode: WidgetModeProgress) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(mode.title, systemImage: mode.symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(color(for: mode.colorName))
            Spacer(minLength: 0)
            ZStack {
                Circle()
                    .stroke(.primary.opacity(0.1), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: min(max(mode.progress, 0), 1))
                    .stroke(color(for: mode.colorName), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 56, height: 56)
            Text(mode.valueText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func mediumModes(_ modes: [WidgetModeProgress]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Today")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(modes) { mode in
                HStack(spacing: 10) {
                    Image(systemName: mode.symbol)
                        .foregroundStyle(color(for: mode.colorName))
                        .frame(width: 18)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mode.title)
                            .font(.caption.weight(.semibold))
                        ProgressView(value: min(max(mode.progress, 0), 1))
                            .tint(color(for: mode.colorName))
                    }
                    Text(shortValue(mode.valueText))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func shortValue(_ text: String) -> String {
        if let of = text.range(of: " of ") {
            return String(text[..<of.lowerBound])
        }
        return text
    }

    private func color(for name: String) -> Color {
        switch name {
        case "run": .red
        case "jog": .orange
        case "walk": .blue
        case "steps": .cyan
        case "energy": .purple
        default: .accentColor
        }
    }
}

extension WidgetSnapshot {
    static let placeholder = WidgetSnapshot(
        updatedAt: .now,
        usesMetric: true,
        enabledTabRaws: ["stepper"],
        modes: [
            WidgetModeProgress(
                tabRaw: "stepper",
                title: "Steps",
                symbol: "shoeprints.fill",
                valueText: "6,420 of 10,000",
                progress: 0.64,
                colorName: "steps"
            )
        ]
    )
}
