import SwiftUI

/// The race being trained for: days to go, goal time and pace, and the
/// estimated time. After race day it shows the best effort at the race
/// distance that day, for a week. Tapping it opens the race.
struct RaceCountdownCard: View {
    @Environment(AppModel.self) private var model

    private var metric: Bool { model.settings.usesMetric }

    var body: some View {
        if let race = model.settings.raceGoal, race.phase() != .expired {
            NavigationLink {
                RaceGoalView()
            } label: {
                content(race)
            }
            .buttonStyle(.plain)
        }
    }

    private func content(_ race: RaceGoal) -> some View {
        let title = race.title(metric: metric)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "flag.checkered")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(ActivityKind.run.color)
                    .frame(width: 44, height: 44)
                    .background(ActivityKind.run.color.opacity(0.15), in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(headline(race, title: title))
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                    Text(race.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(uiColor: .tertiaryLabel))
                    .accessibilityHidden(true)
            }

            switch race.phase() {
            case .finished:
                finished(race)
            default:
                upcoming(race)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func headline(_ race: RaceGoal, title: String) -> String {
        switch race.phase() {
        case .upcoming(let days):
            String(localized: "\(title) in \(days) days", comment: "Race countdown, e.g. Marathon in 42 days")
        case .raceDay:
            String(localized: "\(title) is today", comment: "Race countdown on race day")
        case .finished, .expired:
            String(localized: "How did your \(title) go?", comment: "Race card after race day")
        }
    }

    @ViewBuilder
    private func upcoming(_ race: RaceGoal) -> some View {
        let estimate = RacePredictions.estimate(meters: race.meters, from: model.racePredictions)
        if race.goalSeconds != nil || estimate != nil {
            HStack(alignment: .top, spacing: 12) {
                if let goal = race.goalSeconds {
                    figure(String(localized: "Goal time"), Formatters.duration(goal))
                }
                if let pace = race.goalSecondsPerMeter {
                    figure(String(localized: "Goal pace"), Formatters.pace(secondsPerMeter: pace, metric: metric))
                }
                if let estimate {
                    figure(String(localized: "Estimate"), Formatters.duration(estimate))
                }
            }
        }
    }

    @ViewBuilder
    private func finished(_ race: RaceGoal) -> some View {
        if let best = finishSeconds(race) {
            HStack(alignment: .top, spacing: 12) {
                figure(String(localized: "Your time"), Formatters.duration(best))
                if let goal = race.goalSeconds {
                    figure(String(localized: "Goal time"), Formatters.duration(goal))
                }
            }
        } else {
            Text("No run at the race distance on race day. Tap to remove the race or add your next one.")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The time in the Race tab's result, or while that isn't worked out the
    /// day's best effort.
    private func finishSeconds(_ race: RaceGoal) -> TimeInterval? {
        model.settings.pastRaces.first { $0.matches(race) }.flatMap { model.finishSeconds(for: $0) }
            ?? raceDayEffort(race)
    }

    /// The fastest stretch at the race distance in that day's runs and jogs.
    private func raceDayEffort(_ race: RaceGoal) -> TimeInterval? {
        let day = model.health.stats(
            on: race.date,
            detection: model.settings.detection,
            weightKilograms: model.settings.weightKilograms
        )
        return day.sessions
            .filter { $0.kind != .walk }
            .compactMap { PersonalBests.fastestTime(over: race.meters, in: $0) }
            .min()
    }

    private func figure(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(Color.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
