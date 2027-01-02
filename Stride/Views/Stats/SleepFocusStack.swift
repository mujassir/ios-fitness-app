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

            if period == .daily, Calendar.current.isDateInToday(selectedDay),
               model.sleepStreak.current > 1 {
                SleepStreakCard()
            }

            switch period {
            case .daily:
                if let night = model.health.sleepNight(on: selectedDay), night.hasSleep {
                    NightDetail(
                        night: night,
                        need: SleepInsights.need(
                            for: night.date,
                            nights: model.health.sleepNights,
                            days: model.health.dailyMetrics,
                            goalHours: goalHours
                        ),
                        earlier: SleepInsights.earlierNights(before: night.date, nights: model.health.sleepNights),
                        goalHours: goalHours,
                        goalText: goalText
                    )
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
                        allNights: model.health.sleepNights,
                        days: days,
                        isMonth: period == .month,
                        goalHours: goalHours,
                        goalText: goalText
                    )
                }
            }

            SleepActivityCard()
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
    let need: SleepNeed
    /// Up to 30 nights before this one, for "usual" values.
    let earlier: [SleepNight]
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

            SleepNeedCard(
                asleep: night.asleep,
                usualAsleep: SleepInsights.usual(\.asleep, in: earlier),
                need: need
            )

            AsleepTimelineCard(night: night)

            StageTimelineCard(night: night)

            StageTotalsCard(
                title: String(localized: "Stages"),
                rows: stageRows,
                restorative: night.hasStages ? night.restorative : nil,
                usualRestorative: SleepInsights.usual(\.restorative, in: earlier.filter(\.hasStages))
            )

            if !night.naps.isEmpty {
                NapsCard(naps: night.naps)
            }
        }
    }

    private var stageRows: [StageTotalsCard.Row] {
        let stages: [SleepStage] = night.hasStages ? SleepStage.chartOrder : [.awake, .asleep]
        let total = max(night.inBed, 1)
        return stages.compactMap { stage in
            let seconds = night.duration(of: stage)
            guard seconds > 0 || night.hasStages else { return nil }
            return .init(
                stage: stage,
                seconds: seconds,
                share: seconds / total,
                typical: SleepInsights.typicalShare(of: stage, in: earlier)
            )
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
        /// The usual share over earlier nights (middle half), if known.
        var typical: ClosedRange<Double>? = nil
        var id: SleepStage { stage }
    }

    let title: String
    let rows: [Row]
    /// Deep plus REM, shown under the stages when there are stages.
    var restorative: TimeInterval? = nil
    var usualRestorative: TimeInterval? = nil

    private var showsTypical: Bool { rows.contains { $0.typical != nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.headline)
                Spacer()
                if showsTypical {
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2)
                            .strokeBorder(Color.secondary, style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                            .frame(width: 14, height: 10)
                        Text("Your usual range")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityHidden(true)
                }
            }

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
                            if let typical = row.typical {
                                let low = proxy.size.width * min(typical.lowerBound, 1)
                                let high = proxy.size.width * min(typical.upperBound, 1)
                                RoundedRectangle(cornerRadius: 2)
                                    .strokeBorder(Color.primary.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                                    .frame(width: max(4, high - low), height: 14)
                                    .offset(x: low)
                            }
                        }
                    }
                    .frame(height: row.typical == nil ? 8 : 14)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.stage.title)
                .accessibilityValue(accessibilityValue(row))
            }

            if let restorative {
                Divider()
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Restorative sleep")
                            .font(.subheadline.weight(.semibold))
                        Text("Deep and REM together")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Formatters.sleepDuration(restorative))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                        if let usualRestorative {
                            UsualLabel(value: restorative, usual: usualRestorative)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func accessibilityValue(_ row: Row) -> String {
        let percent = { (value: Double) in value.formatted(.percent.precision(.fractionLength(0))) }
        let value = "\(Formatters.sleepDuration(row.seconds)), \(percent(row.share))"
        guard let typical = row.typical else { return value }
        return value + ", " + String(localized: "usually \(percent(typical.lowerBound)) to \(percent(typical.upperBound))")
    }
}

// MARK: - Week and Month

private struct PeriodDetail: View {
    let summary: SleepPeriodSummary
    let allNights: [Date: SleepNight]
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

            if summary.hasStages {
                RestorativeChartCard(summary: summary, days: days, isMonth: isMonth)
            }

            SleepDebtChartCard(
                summary: summary,
                allNights: allNights,
                days: days,
                isMonth: isMonth,
                goalHours: goalHours
            )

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

/// Every night in the period, newest first, as a bar against the goal,
/// split by stage in the same order and colors as the Time asleep chart.
private struct NightList: View {
    let summary: SleepPeriodSummary
    let goalHours: Double

    /// Time in each sleep stage, Deep first. A night without stages is one
    /// plain Asleep part.
    private func stageParts(_ night: SleepNight) -> [(stage: SleepStage, seconds: TimeInterval)] {
        let stages: [SleepStage] = night.hasStages ? [.deep, .core, .rem] : [.asleep]
        return stages
            .map { ($0, night.duration(of: $0)) }
            .filter { $0.1 > 0 }
    }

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
                        let width = max(4, proxy.size.width * night.asleep / max(maxValue, 1))
                        HStack(spacing: 1) {
                            ForEach(stageParts(night), id: \.stage) { part in
                                Rectangle()
                                    .fill(part.stage.color)
                                    .frame(width: max(1, width * part.seconds / max(night.asleep, 1)))
                            }
                        }
                        .frame(width: width, alignment: .leading)
                        .clipShape(Capsule())
                        .opacity(night.asleep >= goal - 60 ? 1 : 0.55)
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

// MARK: - Issue #32: sleep need, timeline, naps, restorative and debt

/// "Usual 6h 57m" with an arrow up or down, for comparing a night with
/// the 30 nights before it.
private struct UsualLabel: View {
    let value: TimeInterval
    let usual: TimeInterval

    var body: some View {
        let difference = value - usual
        HStack(spacing: 3) {
            if abs(difference) >= 60 {
                Image(systemName: difference > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                    .font(.system(size: 7))
                    .foregroundStyle(difference > 0 ? Color.green : Color.orange)
            }
            Text("Usual \(Formatters.sleepDuration(usual))")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

/// Time asleep against the sleep the night called for: the goal, plus
/// extra after an active day, plus some of the sleep debt.
private struct SleepNeedCard: View {
    let asleep: TimeInterval
    let usualAsleep: TimeInterval?
    let need: SleepNeed

    private var share: Double { asleep / max(need.total, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Hours vs. needed")
                    .font(.headline)
                Spacer()
                Text(share.formatted(.percent.precision(.fractionLength(0))))
                    .font(.title2.weight(.bold).monospacedDigit())
            }

            let scale = max(asleep, need.total, 1)
            bar(
                title: String(localized: "Time asleep"),
                value: asleep,
                scale: scale,
                parts: [(asleep, Palette.sleep)],
                usual: usualAsleep
            )
            bar(
                title: String(localized: "Sleep needed"),
                value: need.total,
                scale: scale,
                parts: [
                    (need.baseline, Color.secondary.opacity(0.55)),
                    (need.activity, Color.green),
                    (need.debt, Color.orange),
                ],
                usual: nil
            )

            VStack(spacing: 8) {
                breakdownRow(String(localized: "Sleep goal"), need.baseline, color: Color.secondary.opacity(0.55), plus: false)
                if need.activity > 0 {
                    breakdownRow(String(localized: "Active day"), need.activity, color: .green, plus: true)
                }
                if need.debt > 0 {
                    breakdownRow(String(localized: "Sleep debt"), need.debt, color: .orange, plus: true)
                }
            }
            .padding(12)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func bar(
        title: String,
        value: TimeInterval,
        scale: TimeInterval,
        parts: [(TimeInterval, Color)],
        usual: TimeInterval?
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(Formatters.sleepDuration(value))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                    if let usual {
                        UsualLabel(value: value, usual: usual)
                    }
                }
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.ringTrack)
                    HStack(spacing: 1.5) {
                        ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                            if part.0 > 0 {
                                Rectangle()
                                    .fill(part.1)
                                    .frame(width: max(3, proxy.size.width * part.0 / scale))
                            }
                        }
                    }
                    .frame(width: proxy.size.width, alignment: .leading)
                    .clipShape(Capsule())
                }
            }
            .frame(height: 10)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(Formatters.sleepDuration(value))
    }

    private func breakdownRow(_ title: String, _ value: TimeInterval, color: Color, plus: Bool) -> some View {
        HStack {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(title)
                .font(.subheadline)
            Spacer()
            Text((plus ? "+" : "") + Formatters.sleepDuration(value))
                .font(.subheadline.weight(.semibold).monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }
}

/// The whole night as one bar: filled while asleep, cut where awake, so
/// each wake-up shows.
private struct AsleepTimelineCard: View {
    let night: SleepNight

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Asleep")
                    .font(.headline)
                Spacer()
                Text("\(night.wakeUps) wake-ups")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if let start = night.bedtime, let end = night.wakeTime, end > start {
                let span = end.timeIntervalSince(start)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6).fill(Palette.ringTrack)
                        ForEach(night.segments.filter(\.stage.isAsleep)) { segment in
                            Rectangle()
                                .fill(Palette.sleep)
                                .frame(width: max(1, proxy.size.width * segment.duration / span))
                                .offset(x: proxy.size.width * segment.start.timeIntervalSince(start) / span)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .frame(height: 28)
                .accessibilityHidden(true)

                HStack {
                    Text(Formatters.clock(start))
                    Spacer()
                    Text(Formatters.sleepDuration(night.asleep))
                    Spacer()
                    Text(Formatters.clock(end))
                }
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Sleep outside the main sleep that day.
private struct NapsCard: View {
    let naps: [SleepNap]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Naps")
                .font(.headline)
            ForEach(naps) { nap in
                HStack {
                    Image(systemName: "powersleep")
                        .foregroundStyle(Palette.sleep)
                    Text("\(Formatters.clock(nap.start))–\(Formatters.clock(nap.end))")
                        .font(.subheadline.monospacedDigit())
                    Spacer()
                    Text(Formatters.sleepDuration(nap.asleep))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                }
                .accessibilityElement(children: .combine)
            }
            Text("Naps count toward sleep debt, not toward the night's time asleep.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// Deep and REM sleep each night, stacked, with the total on top.
private struct RestorativeChartCard: View {
    let summary: SleepPeriodSummary
    let days: [Date]
    let isMonth: Bool

    private struct Bar: Identifiable {
        let night: Date
        let stage: SleepStage
        let hours: Double
        var id: String { "\(night.timeIntervalSinceReferenceDate)-\(stage.rawValue)" }
    }

    private var staged: [SleepNight] { summary.nights.filter(\.hasStages) }

    private var bars: [Bar] {
        staged.flatMap { night in
            [SleepStage.deep, .rem].map { Bar(night: night.date, stage: $0, hours: night.duration(of: $0) / 3600) }
        }
    }

    private var average: TimeInterval {
        guard !staged.isEmpty else { return 0 }
        return staged.reduce(0) { $0 + $1.restorative } / Double(staged.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Restorative sleep")
                    .font(.headline)
                Spacer()
                Text("Avg \(Formatters.sleepDuration(average))")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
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
                if !isMonth {
                    ForEach(staged) { night in
                        PointMark(
                            x: .value("Night", night.date, unit: .day),
                            y: .value("Hours", night.restorative / 3600)
                        )
                        .opacity(0)
                        .annotation(position: .top, spacing: 2) {
                            Text(Formatters.sleepDuration(night.restorative))
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .chartForegroundStyleScale(
                domain: [SleepStage.deep.title, SleepStage.rem.title],
                range: [SleepStage.deep.color, SleepStage.rem.color]
            )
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
            .frame(height: 200)
            .accessibilityLabel("Restorative sleep each night")
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// Sleep debt after each night: time short of the goal over the week
/// before, less any time over it.
private struct SleepDebtChartCard: View {
    let summary: SleepPeriodSummary
    let allNights: [Date: SleepNight]
    let days: [Date]
    let isMonth: Bool
    let goalHours: Double

    private struct Point: Identifiable {
        let night: Date
        let hours: Double
        var id: Date { night }
    }

    private var points: [Point] {
        summary.nights.map { night in
            Point(
                night: night.date,
                hours: SleepInsights.debt(through: night.date, nights: allNights, goalHours: goalHours) / 3600
            )
        }
    }

    var body: some View {
        let latest = points.last?.hours ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Sleep debt")
                    .font(.headline)
                Spacer()
                Text(Formatters.sleepDuration(latest * 3600))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Chart(points) { point in
                BarMark(
                    x: .value("Night", point.night, unit: .day),
                    y: .value("Hours", point.hours),
                    width: .ratio(isMonth ? 0.7 : 0.55)
                )
                .foregroundStyle(Color.orange.gradient)
                .cornerRadius(isMonth ? 2 : 4)
                .annotation(position: .top, spacing: 2) {
                    if !isMonth, point.hours > 0 {
                        Text(Formatters.sleepDuration(point.hours * 3600))
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityLabel(point.night.formatted(.dateTime.weekday(.wide).month().day()))
                .accessibilityValue(Formatters.sleepDuration(point.hours * 3600))
            }
            .chartXScale(domain: NightAxis.domain(days, isMonth: isMonth))
            .chartXAxis { NightAxis.marks(isMonth: isMonth) }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let hours = value.as(Double.self) {
                            Text(Formatters.sleepDuration(hours * 3600))
                        }
                    }
                }
            }
            .frame(height: 180)

            Text("Time short of your goal over the past week, less any extra sleep.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
