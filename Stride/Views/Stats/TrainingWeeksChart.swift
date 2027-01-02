import Charts
import SwiftUI

/// Running tab → Week: Running distance in each of the last weeks, with each
/// week's long run and the weekly goal.
struct TrainingWeeksChart: View {
    let weeks: [TrainingWeek]
    let goalMeters: Double?
    let metric: Bool

    private var unitMeters: Double { metric ? 1000 : PersonalBests.mile }
    private var unit: String { metric ? String(localized: "km", comment: "Unit: kilometres") : String(localized: "mi", comment: "Unit: miles") }

    private var thisWeek: TrainingWeek? { weeks.last }
    private var lastWeek: TrainingWeek? { weeks.dropLast().last }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Running each week")
                .font(.headline)

            Chart {
                ForEach(weeks) { week in
                    BarMark(
                        x: .value("Week", week.start, unit: .weekOfYear),
                        y: .value("Distance", week.meters / unitMeters)
                    )
                    .foregroundStyle(ActivityKind.run.color.gradient)
                    .cornerRadius(4)

                    if week.longestMeters > 0 {
                        PointMark(
                            x: .value("Week", week.start, unit: .weekOfYear),
                            y: .value("Long run", week.longestMeters / unitMeters)
                        )
                        .symbolSize(30)
                        .foregroundStyle(Color.primary)
                    }
                }
                if let goalMeters, goalMeters > 0 {
                    RuleMark(y: .value("Weekly goal", goalMeters / unitMeters))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .foregroundStyle(Color.secondary)
                }
            }
            .chartYAxisLabel(unit)
            .chartXAxis {
                AxisMarks(values: .stride(by: .weekOfYear, count: weeks.count > 12 ? 4 : 2)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .frame(height: 180)
            .accessibilityLabel(Text("Running each week"))

            HStack(spacing: 16) {
                legend(color: ActivityKind.run.color, text: String(localized: "Distance"))
                legend(color: .primary, text: String(localized: "Long run"), dot: true)
                if goalMeters != nil {
                    legend(color: .secondary, text: String(localized: "Weekly goal"), dashed: true)
                }
            }
            .font(.caption)
            .foregroundStyle(Color.secondary)

            if let thisWeek {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Long run this week: \(Formatters.distance(thisWeek.longestMeters, metric: metric))")
                    if let lastWeek {
                        Text(change(from: lastWeek, to: thisWeek))
                            .foregroundStyle(Color.secondary)
                    }
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    /// "6.20 km more than last week" or "fewer", as a plain fact.
    private func change(from last: TrainingWeek, to current: TrainingWeek) -> String {
        let delta = current.meters - last.meters
        let amount = Formatters.distance(abs(delta), metric: metric)
        if abs(delta) < 50 { return String(localized: "About the same as last week") }
        return delta > 0
            ? String(localized: "\(amount) more than last week")
            : String(localized: "\(amount) less than last week")
    }

    private func legend(color: Color, text: String, dot: Bool = false, dashed: Bool = false) -> some View {
        HStack(spacing: 6) {
            if dot {
                Circle().fill(color).frame(width: 7, height: 7)
            } else if dashed {
                Rectangle()
                    .stroke(color, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .frame(width: 14, height: 1)
            } else {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
            }
            Text(text)
        }
    }
}
