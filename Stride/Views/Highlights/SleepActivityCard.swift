import SwiftUI

/// Links between sleep and movement found in the person's own data
/// (issue #39), on the Sleep tab. Hidden until there's enough to compare.
struct SleepActivityCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let insights = model.sleepActivityInsights
        if !insights.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Label("Sleep and activity", systemImage: "link")
                    .font(.headline)
                    .foregroundStyle(Palette.sleep)
                ForEach(insights) { insight in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: symbol(insight.kind))
                            .font(.body.weight(.semibold))
                            .foregroundStyle(tint(insight.kind))
                            .frame(width: 28)
                        Text(text(insight))
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("From the last \(AppModel.insightsLookBackDays) days in Apple Health. A link isn't always the cause.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private func symbol(_ kind: SleepActivityInsight.Kind) -> String {
        switch kind {
        case .sleepAfterStepGoal: "bed.double.fill"
        case .stepsAfterSleepGoal: "shoeprints.fill"
        case .speedAfterSleepGoal: ActivityKind.run.symbol
        }
    }

    private func tint(_ kind: SleepActivityInsight.Kind) -> Color {
        switch kind {
        case .sleepAfterStepGoal: Palette.sleep
        case .stepsAfterSleepGoal: Palette.steps
        case .speedAfterSleepGoal: Palette.run
        }
    }

    private func text(_ insight: SleepActivityInsight) -> String {
        let more = insight.difference > 0
        switch insight.kind {
        case .sleepAfterStepGoal:
            let amount = Formatters.sleepDuration(abs(insight.difference) * 60)
            return more
                ? String(localized: "On days you reach your step goal, you sleep \(amount) longer that night.")
                : String(localized: "On days you reach your step goal, you sleep \(amount) less that night.")
        case .stepsAfterSleepGoal:
            let amount = Formatters.steps(Int(abs(insight.difference).rounded()))
            return more
                ? String(localized: "After nights at your sleep goal, you take \(amount) more steps the next day.")
                : String(localized: "After nights at your sleep goal, you take \(amount) fewer steps the next day.")
        case .speedAfterSleepGoal:
            let amount = abs(insight.relative).formatted(.percent.precision(.fractionLength(0)))
            return more
                ? String(localized: "Your runs and jogs are \(amount) faster after nights at your sleep goal.")
                : String(localized: "Your runs and jogs are \(amount) slower after nights at your sleep goal.")
        }
    }
}
