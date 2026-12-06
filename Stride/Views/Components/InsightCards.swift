import SwiftUI

/// A higher daily goal offered after it's been met on most recent days.
struct GoalRaise {
    var tab: ActivityTab
    var current: Double
    var next: Double
    var daysMet: Int
}

/// Card at the top of today's Summary offering a higher goal, when the
/// person turned Suggest Higher Goals on.
struct InsightCards: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let raise {
            raiseCard(raise)
        }
    }

    // MARK: Higher goal

    private var raise: GoalRaise? {
        let settings = model.settings
        guard settings.suggestsGoalIncreases, model.health.hasLoadedStats else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let days = (1...GoalSuggestions.raiseWindow).compactMap {
            calendar.date(byAdding: .day, value: -$0, to: today)
        }
        let breakdowns = days.map {
            model.health.stats(on: $0, detection: settings.detection, weightKilograms: settings.weightKilograms)
        }
        for tab in SummaryRings.shownTabs(settings) {
            guard !settings.isGoalSuggestionSnoozed(tab),
                  let goal = settings.dailyGoal(for: tab) else { continue }
            let progress = breakdowns.map {
                SummaryRings.ring(for: tab, settings: settings, breakdown: $0, goalPeriod: .daily).progress
            }
            guard GoalSuggestions.shouldRaise(dailyProgress: progress),
                  let next = GoalSuggestions.raised(
                      goal,
                      increment: settings.dailyGoalIncrement(for: tab),
                      upperBound: settings.dailyGoalUpperBound(for: tab)
                  )
            else { continue }
            return GoalRaise(tab: tab, current: goal, next: next, daysMet: progress.filter { $0 >= 1 }.count)
        }
        return nil
    }

    private func raiseCard(_ raise: GoalRaise) -> some View {
        let settings = model.settings
        let title = raise.tab == .stepper ? String(localized: "Steps") : raise.tab.title
        return VStack(alignment: .leading, spacing: 10) {
            Label("Ready for more?", systemImage: "arrow.up.forward.circle.fill")
                .font(.headline)
                .foregroundStyle(raise.tab.color)
            Text("You met your \(title.lowercased()) goal on \(raise.daysMet) of the last \(GoalSuggestions.raiseWindow) days. Try \(settings.formattedDailyGoal(raise.next, for: raise.tab)) a day instead of \(settings.formattedDailyGoal(raise.current, for: raise.tab))?")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Button("Raise Goal") {
                    withAnimation {
                        settings.setDailyGoal(raise.next, for: raise.tab)
                        settings.snoozeGoalSuggestion(raise.tab)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(raise.tab.color)
                Button("Not Now") {
                    withAnimation { settings.snoozeGoalSuggestion(raise.tab) }
                }
                .buttonStyle(.bordered)
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
