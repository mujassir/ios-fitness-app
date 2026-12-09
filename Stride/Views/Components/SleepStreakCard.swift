import SwiftUI

/// Sleep tab, Daily: nights in a row at the sleep goal, and the best run.
/// Last night breaks it only once it's recorded and short.
struct SleepStreakCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let streak = model.sleepStreak
        let best = model.settings.bestSleepStreak(for: streak)
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Label("Sleep streak", systemImage: "moon.stars.fill")
                    .font(.headline)
                    .foregroundStyle(Palette.sleep)
                Text("\(streak.current) nights")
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
                Text("\(best) nights")
                    .font(.headline.monospacedDigit())
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func hint(_ streak: SleepStreak) -> String {
        let goal = Formatters.sleepDuration(model.settings.sleepGoalHours * 3600)
        switch streak.lastNight {
        case .met:
            return String(localized: "Last night met your goal. Keep it going tonight.")
        case .missed:
            return String(localized: "Last night was short of \(goal). Sleep \(goal) tonight to start again.")
        case .pending where streak.current > 0:
            return String(localized: "Last night isn't in Health yet. Your streak stands until it is.")
        case .pending:
            return String(localized: "Sleep \(goal) tonight to start a streak.")
        }
    }
}
