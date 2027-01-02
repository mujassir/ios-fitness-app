import SwiftUI

/// Summary card: days in a row at the daily step goal, and the best run.
/// Today keeps the streak going until it ends (issue #22).
struct StepStreakCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        // Hidden while Health returns nothing: "0 days" would be wrong, and
        // the No Health data card already explains it.
        if model.health.hasLoadedStats, !model.health.stepHistory.isEmpty,
           !model.health.accessLikelyMissing {
            card(model.stepStreak)
        }
    }

    private func card(_ streak: StepStreak) -> some View {
        let best = model.settings.bestStepStreak(for: streak)
        return HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Label("Step streak", systemImage: "flame.fill")
                    .font(.headline)
                    .foregroundStyle(Palette.steps)
                Text("\(streak.current) days")
                    .font(.title2.weight(.bold).monospacedDigit())
                Text(hint(streak))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6) {
                Text("Best")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("\(best) days")
                    .font(.headline.monospacedDigit())
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func hint(_ streak: StepStreak) -> String {
        let goal = Formatters.steps(model.settings.dailyStepGoal)
        if streak.todayMet {
            return String(localized: "Goal met today. Keep it going tomorrow.")
        }
        if streak.current > 0 {
            return String(localized: "Reach \(goal) steps today to keep it going.")
        }
        return String(localized: "Reach \(goal) steps today to start a streak.")
    }
}
