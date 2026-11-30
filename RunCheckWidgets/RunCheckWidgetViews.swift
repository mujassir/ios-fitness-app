import SwiftUI
import WidgetKit

// MARK: - Home Screen

struct SmallWidgetView: View {
    let mode: WidgetDisplayMode
    let period: RunCheckWidgetPeriod

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(mode.title, systemImage: mode.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(WidgetPalette.color(mode.colorName))
                    .lineLimit(1)
                Spacer(minLength: 0)
                if mode.goalMet {
                    GoalBadge()
                }
            }
            Text(period.title)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Spacer(minLength: 0)
            HStack {
                Spacer(minLength: 0)
                GoalRing(
                    progress: mode.progress,
                    color: WidgetPalette.color(mode.colorName),
                    goalMet: mode.goalMet,
                    lineWidth: 9
                )
                .frame(width: 64, height: 64)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
            Text(mode.goalMet ? "Goal!" : mode.shortValue)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(mode.goalMet ? WidgetPalette.color(mode.colorName) : .secondary)
                .lineLimit(1)
            if !mode.goalMet {
                Text(mode.valueText)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }
}

struct MediumWidgetView: View {
    let modes: [WidgetDisplayMode]
    let period: RunCheckWidgetPeriod

    var body: some View {
        if modes.count > 1 {
            allModesLayout
        } else if let mode = modes.first {
            singleModeLayout(mode)
        }
    }

    private var allModesLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                WidgetConcentricRings(modes: Array(modes.prefix(5)))
                    .frame(width: period == .daily ? 96 : 72, height: period == .daily ? 96 : 72)
                VStack(alignment: .leading, spacing: 6) {
                    Text(period.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ForEach(Array(modes.prefix(period == .daily ? 4 : 3))) { mode in
                        modeListRow(mode)
                    }
                }
            }
            if period != .daily, let primary = modes.first {
                compareSection(for: primary)
            }
        }
    }

    private func singleModeLayout(_ mode: WidgetDisplayMode) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Label(mode.title, systemImage: mode.symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(WidgetPalette.color(mode.colorName))
                        if mode.goalMet {
                            GoalBadge()
                        }
                    }
                    Text(period.title)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Text(mode.goalMet ? "Goal reached" : mode.shortValue)
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(mode.goalMet ? WidgetPalette.color(mode.colorName) : .primary)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    if period == .daily, !mode.goalMet {
                        Text(mode.valueText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 0)
                GoalRing(
                    progress: mode.progress,
                    color: WidgetPalette.color(mode.colorName),
                    goalMet: mode.goalMet,
                    lineWidth: 10
                )
                .frame(width: 64, height: 64)
            }
            if period == .daily {
                WeekStrip(days: mode.week, color: WidgetPalette.color(mode.colorName))
            } else {
                compareSection(for: mode)
            }
        }
    }

    @ViewBuilder
    private func compareSection(for mode: WidgetDisplayMode) -> some View {
        if let series = mode.compare, !series.isEmpty {
            CompareSparkline(series: series, color: WidgetPalette.color(mode.colorName))
                .frame(height: 44)
        } else if !mode.week.isEmpty {
            // Fallback when compare series isn't in the snapshot yet.
            WeekBarsWithAverage(days: mode.week, color: WidgetPalette.color(mode.colorName))
                .frame(height: 44)
        }
    }

    private func modeListRow(_ mode: WidgetDisplayMode) -> some View {
        HStack(spacing: 8) {
            Image(systemName: mode.symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(WidgetPalette.color(mode.colorName))
                .frame(width: 16)
            Text(mode.title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
            Spacer(minLength: 0)
            if mode.goalMet {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(WidgetPalette.color(mode.colorName))
            } else {
                Text(mode.shortValue)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

struct LargeWidgetView: View {
    let modes: [WidgetDisplayMode]
    let period: RunCheckWidgetPeriod
    let updatedAt: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(modes.count > 1 ? period.title : (modes.first.map { "\($0.title) · \(period.title)" } ?? period.title))
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                if modes.contains(where: \.goalMet) {
                    GoalBadge(label: "Goal")
                }
                Text(updatedAt, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            if modes.count > 1 {
                multiModeBody
            } else if let mode = modes.first {
                singleModeBody(mode)
            }
            Spacer(minLength: 0)
        }
    }

    private var multiModeBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 16) {
                WidgetConcentricRings(modes: Array(modes.prefix(5)))
                    .frame(width: 120, height: 120)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(modes) { mode in
                        modeRow(mode)
                    }
                }
            }
            if period == .daily, let primary = modes.first, !primary.week.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last 7 days · \(primary.title)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    WeekBars(days: primary.week, color: WidgetPalette.color(primary.colorName))
                        .frame(height: 56)
                }
            } else {
                PeriodFillGrid(modes: modes)
            }
        }
    }

    private func singleModeBody(_ mode: WidgetDisplayMode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 18) {
                GoalRing(
                    progress: mode.progress,
                    color: WidgetPalette.color(mode.colorName),
                    goalMet: mode.goalMet,
                    lineWidth: 12
                )
                .frame(width: 100, height: 100)
                VStack(alignment: .leading, spacing: 6) {
                    Label(mode.title, systemImage: mode.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WidgetPalette.color(mode.colorName))
                    Text(mode.goalMet ? "Goal reached" : mode.shortValue)
                        .font(.largeTitle.bold().monospacedDigit())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text(mode.valueText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            if period == .daily {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last 7 days")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    WeekBars(days: mode.week, color: WidgetPalette.color(mode.colorName))
                        .frame(height: 72)
                }
            } else {
                PeriodFillExpanded(mode: mode, period: period)
            }
        }
    }

    private func modeRow(_ mode: WidgetDisplayMode) -> some View {
        HStack(spacing: 8) {
            Image(systemName: mode.symbol)
                .foregroundStyle(WidgetPalette.color(mode.colorName))
                .frame(width: 18)
            Text(mode.title)
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 0)
            if mode.goalMet {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(WidgetPalette.color(mode.colorName))
            } else {
                Text(mode.shortValue)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Weekly / monthly compare graph (current vs average)

struct CompareSparkline: View {
    let series: WidgetCompareSeries
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                legendDot(color, "Now")
                legendDot(Color.secondary.opacity(0.7), "Avg")
                Spacer(minLength: 0)
            }
            GeometryReader { geo in
                let maxY = max(series.current.max() ?? 0, series.average.max() ?? 0, 1)
                ZStack {
                    linePath(series.average, size: geo.size, maxY: maxY)
                        .stroke(
                            Color.secondary.opacity(0.45),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 3])
                        )
                    linePath(series.current, size: geo.size, maxY: maxY)
                        .stroke(color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Current versus average")
    }

    private func legendDot(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 4) {
            Capsule()
                .fill(color)
                .frame(width: 10, height: 3)
            Text(title)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
        }
    }

    private func linePath(_ values: [Double], size: CGSize, maxY: Double) -> Path {
        guard values.count > 1, size.width > 1, size.height > 1 else { return Path() }
        let step = size.width / CGFloat(values.count - 1)
        var path = Path()
        for (index, value) in values.enumerated() {
            let x = CGFloat(index) * step
            let y = size.height * (1 - CGFloat(value / maxY))
            if index == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return path
    }
}

/// Fallback bars + average when compare series isn't available yet.
struct WeekBarsWithAverage: View {
    let days: [WidgetDayProgress]
    let color: Color

    private var average: Double {
        guard !days.isEmpty else { return 0 }
        return days.map(\.progress).reduce(0, +) / Double(days.count)
    }

    var body: some View {
        GeometryReader { geo in
            let maxProgress = max(days.map(\.progress).max() ?? 1, average, 0.01)
            let barWidth = max(4, (geo.size.width - CGFloat(days.count - 1) * 4) / CGFloat(max(days.count, 1)))
            ZStack(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(days) { day in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(day.goalMet ? color : color.opacity(0.35))
                            .frame(
                                width: barWidth,
                                height: max(4, geo.size.height * CGFloat(min(day.progress, maxProgress) / maxProgress))
                            )
                    }
                }
                if average > 0 {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.55))
                        .frame(width: geo.size.width, height: 1)
                        .offset(y: -geo.size.height * CGFloat(average / maxProgress))
                }
            }
        }
    }
}

struct PeriodFillExpanded: View {
    let mode: WidgetDisplayMode
    let period: RunCheckWidgetPeriod

    private var percent: Int {
        Int((min(max(mode.progress, 0), 1) * 100).rounded())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(percent)%")
                        .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(WidgetPalette.color(mode.colorName))
                    Text(mode.goalMet ? "Goal reached" : "\(period.title) progress")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 6) {
                    statChip("Now", mode.shortValue)
                    statChip("Goal", goalOnly)
                }
            }
            ProgressView(value: min(max(mode.progress, 0), 1))
                .tint(WidgetPalette.color(mode.colorName))
            if !mode.week.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Recent days")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    WeekBars(days: mode.week, color: WidgetPalette.color(mode.colorName))
                        .frame(height: 52)
                }
            }
        }
    }

    private var goalOnly: String {
        if let of = mode.valueText.range(of: " of ") {
            return String(mode.valueText[of.upperBound...])
        }
        return mode.valueText
    }

    private func statChip(_ label: String, _ value: String) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct PeriodFillGrid: View {
    let modes: [WidgetDisplayMode]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Progress")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(modes) { mode in
                HStack(spacing: 8) {
                    Image(systemName: mode.symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(WidgetPalette.color(mode.colorName))
                        .frame(width: 16)
                    ProgressView(value: min(max(mode.progress, 0), 1))
                        .tint(WidgetPalette.color(mode.colorName))
                    Text("\(Int((min(max(mode.progress, 0), 1) * 100).rounded()))%")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }
            }
        }
    }
}

// MARK: - Lock Screen

struct CircularAccessoryView: View {
    let mode: WidgetDisplayMode

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            GoalRing(
                progress: mode.progress,
                color: .primary,
                goalMet: mode.goalMet,
                lineWidth: 5
            )
            .padding(4)
            if mode.goalMet {
                Image(systemName: "checkmark")
                    .font(.system(size: 16, weight: .bold))
            } else {
                Image(systemName: mode.symbol)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
    }
}

struct RectangularAccessoryView: View {
    let mode: WidgetDisplayMode
    var periodTitle: String = "Today"

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: mode.symbol)
                Text(mode.title)
                    .fontWeight(.semibold)
                if mode.goalMet {
                    Image(systemName: "checkmark.circle.fill")
                }
            }
            .font(.caption)
            Text(periodTitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
            ProgressView(value: min(max(mode.progress, 0), 1))
            Text(mode.goalMet ? "Goal reached" : mode.shortValue)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

struct InlineAccessoryView: View {
    let mode: WidgetDisplayMode

    var body: some View {
        if mode.goalMet {
            Label("\(mode.title) Goal", systemImage: "checkmark.circle.fill")
        } else {
            Text("\(mode.title) \(Int(min(max(mode.progress, 0), 1) * 100))%")
        }
    }
}

// MARK: - Pieces

struct GoalBadge: View {
    var label: String = "Goal"

    var body: some View {
        Text(label)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.green.opacity(0.2), in: Capsule())
            .foregroundStyle(.green)
    }
}

struct GoalRing: View {
    let progress: Double
    let color: Color
    let goalMet: Bool
    var lineWidth: CGFloat = 8

    var body: some View {
        let clamped = min(max(progress, 0), 1)
        ZStack {
            Circle()
                .stroke(color.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if goalMet {
                Image(systemName: "checkmark")
                    .font(.system(size: lineWidth * 1.6, weight: .bold))
                    .foregroundStyle(color)
            }
        }
    }
}

struct WidgetConcentricRings: View {
    let modes: [WidgetDisplayMode]

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let count = CGFloat(max(modes.count, 1))
            let gap: CGFloat = 3
            let line = min(14, (size / 2 - gap * (count - 1)) / count * 0.9)
            ZStack {
                ForEach(Array(modes.enumerated()), id: \.element.id) { index, mode in
                    let inset = CGFloat(index) * (line + gap) + line / 2
                    let color = WidgetPalette.color(mode.colorName)
                    ZStack {
                        Circle()
                            .stroke(color.opacity(0.18), lineWidth: line)
                        Circle()
                            .trim(from: 0, to: min(max(mode.progress, 0), 1))
                            .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .padding(inset)
                }
                if modes.contains(where: \.goalMet) {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct WeekStrip: View {
    let days: [WidgetDayProgress]
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(days) { day in
                VStack(spacing: 3) {
                    Circle()
                        .fill(day.goalMet ? color : color.opacity(0.2))
                        .frame(width: 8, height: 8)
                        .overlay {
                            if day.goalMet {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 5, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                    Text(day.weekday)
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct WeekBars: View {
    let days: [WidgetDayProgress]
    let color: Color

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(days) { day in
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(day.goalMet ? color : color.opacity(0.35))
                        .frame(maxWidth: .infinity)
                        .frame(height: max(8, 56 * min(max(day.progress, 0), 1.2) / 1.2))
                        .overlay(alignment: .top) {
                            if day.goalMet {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.top, 2)
                            }
                        }
                    Text(day.weekday)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

enum WidgetPalette {
    static func color(_ name: String) -> Color {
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
