import SwiftUI
import Charts

extension SleepStage {
    var color: Color {
        switch self {
        case .awake: .orange
        case .rem: .cyan
        case .core: .blue
        case .deep: Palette.sleep
        case .asleep: .blue
        case .inBed: Color.secondary.opacity(0.5)
        }
    }
}

/// The Sleep tab: last night in Daily, every night of the week or month in
/// Week and Month. Nights are filed under the morning they end.
struct SleepFocusStack: View {
    @Environment(AppModel.self) private var model
    let period: StatsPeriod
    let caption: String
    /// Days in the period up to today.
    let days: [Date]
    let selectedDay: Date

    private var goalHours: Double { model.settings.sleepGoalHours }
    private var goalText: String { Formatters.sleepDuration(goalHours * 3600) }

    var body: some View {
        VStack(spacing: 20) {
            CaptionShareRow(caption: caption, content: nil)

            switch period {
            case .daily:
                if let night = model.health.sleepNight(on: selectedDay), night.hasSleep {
                    NightDetail(night: night, goalHours: goalHours, goalText: goalText)
                } else {
                    HealthAccessBanner(isEmpty: true)
                    emptyCard(String(localized: "No sleep recorded for this night."))
                }
            case .week, .month:
                let nights = days.compactMap(model.health.sleepNight(on:))
                let summary = SleepPeriodSummary(nights: nights)
                if summary.isEmpty {
                    HealthAccessBanner(isEmpty: true)
                    emptyCard(
                        period == .week
                            ? String(localized: "No sleep recorded for this week.")
                            : String(localized: "No sleep recorded for this month.")
                    )
                } else {
                    PeriodDetail(
                        summary: summary,
                        days: days,
                        isMonth: period == .month,
                        goalHours: goalHours,
                        goalText: goalText
                    )
                }
            }
        }
    }

    private func emptyCard(_ title: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "bed.double")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(Palette.sleep)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("Sleep comes from Apple Health: an Apple Watch worn to bed, the iPhone Sleep Focus schedule, or another sleep app.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - Daily

private struct NightDetail: View {
    let night: SleepNight
    let goalHours: Double
    let goalText: String

    var body: some View {
        VStack(spacing: 20) {
            GoalRingView(
                progress: night.asleep / (goalHours * 3600),
                value: Formatters.sleepDuration(night.asleep),
                caption: String(localized: "asleep of \(goalText)"),
                color: Palette.sleep
            )
            .frame(maxWidth: 280)
            .frame(maxWidth: .infinity)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Bedtime"),
                    value: night.bedtime.map(Formatters.clock) ?? "—",
                    unit: "",
                    symbol: "moon.fill"
                )
                MetricTile(
                    title: String(localized: "Wake Up"),
                    value: night.wakeTime.map(Formatters.clock) ?? "—",
                    unit: "",
                    symbol: "sun.max.fill"
                )
                MetricTile(
                    title: String(localized: "In Bed"),
                    value: Formatters.sleepDuration(night.inBed),
                    unit: "",
                    symbol: "bed.double.fill"
                )
                MetricTile(
                    title: String(localized: "Efficiency"),
                    value: night.efficiency.map { ($0 * 100).formatted(.number.precision(.fractionLength(0))) } ?? "—",
                    unit: "%",
                    symbol: "gauge.with.needle.fill"
                )
                MetricTile(
                    title: String(localized: "Awake"),
                    value: Formatters.sleepDuration(night.awake),
                    unit: "",
                    symbol: "eye.fill"
                )
                MetricTile(
                    title: String(localized: "Woke Up"),
                    value: night.wakeUps.formatted(),
                    unit: String(localized: "times"),
                    symbol: "arrow.up.circle.fill"
                )
            }

            StageTimelineCard(night: night)

            StageTotalsCard(
                title: String(localized: "Stages"),
                rows: stageRows
            )
        }
    }

    private var stageRows: [StageTotalsCard.Row] {
        let stages: [SleepStage] = night.hasStages ? SleepStage.chartOrder : [.awake, .asleep]
        let total = max(night.inBed, 1)
        return stages.compactMap { stage in
            let seconds = night.duration(of: stage)
            guard seconds > 0 || night.hasStages else { return nil }
            return .init(stage: stage, seconds: seconds, share: seconds / total)
        }
    }
}

/// When each stage happened through the night, like the Health app's chart.
private struct StageTimelineCard: View {
    let night: SleepNight

    private var stages: [SleepStage] {
        let present = Set(night.segments.map(\.stage))
        let order: [SleepStage] = [.awake, .inBed, .rem, .core, .deep, .asleep]
        return order.filter(present.contains)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sleep stages")
                .font(.headline)

            Chart(night.segments) { segment in
                RectangleMark(
                    xStart: .value("Start", segment.start),
                    xEnd: .value("End", segment.end),
                    y: .value("Stage", segment.stage.title),
                    height: .ratio(0.8)
                )
                .foregroundStyle(segment.stage.color)
                .cornerRadius(3)
                .accessibilityLabel(segment.stage.title)
                .accessibilityValue(
                    "\(Formatters.clock(segment.start)) – \(Formatters.clock(segment.end)), \(Formatters.sleepDuration(segment.duration))"
                )
            }
            .chartYScale(domain: stages.map(\.title))
            .chartXAxis {
                AxisMarks(values: hourMarks) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour())
                }
            }
            .frame(height: CGFloat(stages.count) * 36 + 30)

            HStack {
                if let start = night.bedtime {
                    Text(Formatters.clock(start))
                }
                Spacer()
                if let end = night.wakeTime {
                    Text(Formatters.clock(end))
                }
            }
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    /// Whole hours inside the night, every two or three, kept clear of
    /// the edges so their labels aren't cut off.
    private var hourMarks: [Date] {
        guard let start = night.bedtime, let end = night.wakeTime else { return [] }
        let calendar = Calendar.current
        let stride = end.timeIntervalSince(start) > 8 * 3600 ? 3 : 2
        var hour = calendar.dateInterval(of: .hour, for: start)?.end ?? start
        while calendar.component(.hour, from: hour) % stride != 0 {
            hour = hour.addingTimeInterval(3600)
        }
        var marks: [Date] = []
        while hour < end.addingTimeInterval(-40 * 60) {
            if hour > start.addingTimeInterval(20 * 60) { marks.append(hour) }
            hour = hour.addingTimeInterval(Double(stride) * 3600)
        }
        return marks
    }
}

/// Time in each stage with its share of the night.
private struct StageTotalsCard: View {
    struct Row: Identifiable {
        let stage: SleepStage
        let seconds: TimeInterval
        let share: Double
        var id: SleepStage { stage }
    }

    let title: String
    let rows: [Row]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Circle()
                            .fill(row.stage.color)
                            .frame(width: 10, height: 10)
                        Text(row.stage.title)
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(Formatters.sleepDuration(row.seconds))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                        Text(row.share.formatted(.percent.precision(.fractionLength(0))))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 48, alignment: .trailing)
                    }
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.ringTrack)
                            Capsule()
                                .fill(row.stage.color)
                                .frame(width: max(4, proxy.size.width * min(row.share, 1)))
                        }
                    }
                    .frame(height: 8)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.stage.title)
                .accessibilityValue(
                    "\(Formatters.sleepDuration(row.seconds)), \(row.share.formatted(.percent.precision(.fractionLength(0))))"
                )
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - Week and Month

private struct PeriodDetail: View {
    let summary: SleepPeriodSummary
    let days: [Date]
    let isMonth: Bool
    let goalHours: Double
    let goalText: String

    var body: some View {
        VStack(spacing: 20) {
            GoalRingView(
                progress: summary.averageAsleep / (goalHours * 3600),
                value: Formatters.sleepDuration(summary.averageAsleep),
                caption: String(localized: "average night of \(goalText)"),
                color: Palette.sleep
            )
            .frame(maxWidth: 280)
            .frame(maxWidth: .infinity)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Goal Met"),
                    value: String(localized: "\(summary.nightsMeeting(goalHours: goalHours)) of \(summary.count)"),
                    unit: String(localized: "nights"),
                    symbol: "checkmark.circle.fill"
                )
                MetricTile(
                    title: String(localized: "Avg In Bed"),
                    value: Formatters.sleepDuration(summary.averageInBed),
                    unit: "",
                    symbol: "bed.double.fill"
                )
                MetricTile(
                    title: String(localized: "Avg Bedtime"),
                    value: clock(summary.averageBedtimeHours),
                    unit: "",
                    symbol: "moon.fill"
                )
                MetricTile(
                    title: String(localized: "Avg Wake Up"),
                    value: clock(summary.averageWakeHours),
                    unit: "",
                    symbol: "sun.max.fill"
                )
                MetricTile(
                    title: String(localized: "Efficiency"),
                    value: summary.averageEfficiency.map { ($0 * 100).formatted(.number.precision(.fractionLength(0))) } ?? "—",
                    unit: "%",
                    symbol: "gauge.with.needle.fill"
                )
                MetricTile(
                    title: String(localized: "Consistency"),
                    value: summary.bedtimeSpreadMinutes.map { "±" + Int($0.rounded()).formatted() } ?? "—",
                    unit: String(localized: "min"),
                    symbol: "metronome.fill"
                )
            }

            AsleepChartCard(
                summary: summary,
                days: days,
                isMonth: isMonth,
                goalHours: goalHours
            )

            ScheduleChartCard(summary: summary, days: days, isMonth: isMonth)

            StageTotalsCard(
                title: summary.hasStages ? String(localized: "Average stages") : String(localized: "Average night"),
                rows: stageRows
            )

            NightList(summary: summary, goalHours: goalHours)
        }
    }

    private var stageRows: [StageTotalsCard.Row] {
        let stages: [SleepStage] = summary.hasStages ? SleepStage.chartOrder : [.awake, .asleep]
        let rows = stages.map { ($0, summary.averageDuration(of: $0)) }
        let total = max(rows.reduce(0) { $0 + $1.1 }, 1)
        return rows.map { .init(stage: $0.0, seconds: $0.1, share: $0.1 / total) }
    }

    /// An average clock time worked out on the noon-to-noon scale.
    private func clock(_ hours: Double?) -> String {
        guard let hours else { return "—" }
        let reference = Calendar.current.startOfDay(for: .now)
        return Formatters.clock(SleepPeriodSummary.date(clockHours: hours, night: reference))
    }
}

/// Axis helpers shared by the Week and Month charts.
private enum NightAxis {
    static func domain(_ days: [Date], isMonth: Bool) -> ClosedRange<Date> {
        let calendar = Calendar.current
        let first = days.min() ?? calendar.startOfDay(for: .now)
        let last: Date
        if isMonth {
            last = calendar.dateInterval(of: .month, for: first)?.end ?? first
        } else {
            let start = StatsPeriod.startOfWeek(containing: first)
            last = calendar.date(byAdding: .day, value: 7, to: start) ?? first
            return start...last
        }
        let monthStart = calendar.dateInterval(of: .month, for: first)?.start ?? first
        return monthStart...last
    }

    @AxisContentBuilder
    static func marks(isMonth: Bool) -> some AxisContent {
        if isMonth {
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.day())
            }
        } else {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
            }
        }
    }
}

/// Hours asleep each night, stacked by stage, against the goal and average.
private struct AsleepChartCard: View {
    let summary: SleepPeriodSummary
    let days: [Date]
    let isMonth: Bool
    let goalHours: Double

    private struct Bar: Identifiable {
        let night: Date
        let stage: SleepStage
        let hours: Double
        var id: String { "\(night.timeIntervalSinceReferenceDate)-\(stage.rawValue)" }
    }

    private var bars: [Bar] {
        summary.nights.flatMap { night in
            let stages: [SleepStage] = night.hasStages ? [.deep, .core, .rem] : [.asleep]
            return stages.map { Bar(night: night.date, stage: $0, hours: night.duration(of: $0) / 3600) }
        }
    }

    private var legendStages: [SleepStage] {
        let used = Set(bars.filter { $0.hours > 0 }.map(\.stage))
        return [.deep, .core, .rem, .asleep].filter(used.contains)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Time asleep")
                    .font(.headline)
                Spacer()
                legendLine(String(localized: "Goal"), color: .secondary, dashed: true)
                legendLine(String(localized: "Average"), color: Palette.sleep, dashed: false)
            }

            Chart {
                ForEach(bars) { bar in
                    BarMark(
                        x: .value("Night", bar.night, unit: .day),
                        y: .value("Hours", bar.hours),
                        width: .ratio(isMonth ? 0.7 : 0.55)
                    )
                    .foregroundStyle(by: .value("Stage", bar.stage.title))
                    .cornerRadius(isMonth ? 2 : 4)
                }
                RuleMark(y: .value("Goal", goalHours))
                    .foregroundStyle(Color.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                RuleMark(y: .value("Average", summary.averageAsleep / 3600))
                    .foregroundStyle(Palette.sleep)
                    .lineStyle(StrokeStyle(lineWidth: 2))
            }
            .chartForegroundStyleScale(
                domain: legendStages.map(\.title),
                range: legendStages.map(\.color)
            )
            .chartLegend(legendStages.count > 1 ? .visible : .hidden)
            .chartXScale(domain: NightAxis.domain(days, isMonth: isMonth))
            .chartXAxis { NightAxis.marks(isMonth: isMonth) }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let hours = value.as(Double.self) {
                            Text(Formatters.sleepDuration(hours * 3600))
                        }
                    }
                }
            }
            .frame(height: 220)
            .accessibilityLabel("Time asleep each night")
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func legendLine(_ title: String, color: Color, dashed: Bool) -> some View {
        HStack(spacing: 4) {
            Capsule()
                .fill(color)
                .frame(width: 12, height: dashed ? 1.5 : 2.5)
                .opacity(dashed ? 0.8 : 1)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// When each night started and ended, as floating bars from bedtime down
/// to wake-up, with the average bedtime and wake-up marked.
private struct ScheduleChartCard: View {
    let summary: SleepPeriodSummary
    let days: [Date]
    let isMonth: Bool

    private struct Span: Identifiable {
        let night: Date
        let bed: Double
        let wake: Double
        var id: Date { night }
    }

    private var spans: [Span] {
        summary.nights.compactMap { night in
            guard let bed = night.bedtime, let wake = night.wakeTime else { return nil }
            return Span(
                night: night.date,
                bed: SleepPeriodSummary.clockHours(bed, night: night.date),
                wake: SleepPeriodSummary.clockHours(wake, night: night.date)
            )
        }
    }

    /// Whole hours around the earliest bedtime and latest wake-up. The
    /// chart plots minus the hour so evening sits at the top.
    private var range: ClosedRange<Double> {
        let low = (spans.map(\.bed).min() ?? 10).rounded(.down) - 1
        let high = (spans.map(\.wake).max() ?? 20).rounded(.up) + 1
        return -high ... -low
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sleep schedule")
                .font(.headline)

            Chart {
                ForEach(spans) { span in
                    BarMark(
                        x: .value("Night", span.night, unit: .day),
                        yStart: .value("Bedtime", -span.bed),
                        yEnd: .value("Wake up", -span.wake),
                        width: .ratio(isMonth ? 0.6 : 0.4)
                    )
                    .foregroundStyle(Palette.sleep.gradient)
                    .clipShape(Capsule())
                    .accessibilityLabel(span.night.formatted(.dateTime.weekday(.wide).month().day()))
                    .accessibilityValue("\(clockLabel(span.bed)) – \(clockLabel(span.wake))")
                }
                if let bed = summary.averageBedtimeHours {
                    RuleMark(y: .value("Avg bedtime", -bed))
                        .foregroundStyle(Color.secondary)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
                if let wake = summary.averageWakeHours {
                    RuleMark(y: .value("Avg wake up", -wake))
                        .foregroundStyle(Color.secondary)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
            }
            .chartYScale(domain: range)
            .chartXScale(domain: NightAxis.domain(days, isMonth: isMonth))
            .chartXAxis { NightAxis.marks(isMonth: isMonth) }
            .chartYAxis {
                AxisMarks(position: .leading, values: .stride(by: 2)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let y = value.as(Double.self) {
                            Text(clockLabel(-y))
                        }
                    }
                }
            }
            .frame(height: 240)
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func clockLabel(_ hours: Double) -> String {
        let reference = Calendar.current.startOfDay(for: .now)
        let date = SleepPeriodSummary.date(clockHours: hours, night: reference)
        if hours.rounded() == hours {
            return date.formatted(.dateTime.hour())
        }
        return Formatters.clock(date)
    }
}

/// Every night in the period, newest first, as a bar against the goal.
private struct NightList: View {
    let summary: SleepPeriodSummary
    let goalHours: Double

    var body: some View {
        let nights = summary.nights.sorted { $0.date > $1.date }
        let goal = goalHours * 3600
        let maxValue = max(goal, nights.map(\.asleep).max() ?? 0)
        VStack(alignment: .leading, spacing: 12) {
            Text("By each night")
                .font(.headline)

            ForEach(nights) { night in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(night.date.formatted(.dateTime.weekday(.abbreviated).day()))
                            .font(.subheadline.monospacedDigit())
                        if let bed = night.bedtime, let wake = night.wakeTime {
                            Text("\(Formatters.clock(bed))–\(Formatters.clock(wake))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    .frame(width: 96, alignment: .leading)
                    GeometryReader { proxy in
                        Capsule()
                            .fill(Palette.sleep.opacity(night.asleep >= goal - 60 ? 1 : 0.45))
                            .frame(width: max(4, proxy.size.width * night.asleep / max(maxValue, 1)))
                    }
                    .frame(height: 10)
                    Text(Formatters.sleepDuration(night.asleep))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .frame(width: 64, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(night.date.formatted(.dateTime.weekday(.wide).month().day()))
                .accessibilityValue(Formatters.sleepDuration(night.asleep))
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
