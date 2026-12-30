import SwiftUI

/// The Race tab: the next race, estimated times, training, and every past
/// race with its result.
struct RaceTabView: View {
    @Environment(AppModel.self) private var model

    private var metric: Bool { model.settings.usesMetric }
    private var races: [PastRace] { model.settings.pastRaces }

    private var hasNextRace: Bool {
        switch model.settings.raceGoal?.phase() {
        case .upcoming, .raceDay: true
        case .finished, .expired, nil: false
        }
    }

    private var suggestions: [RaceSuggestions.Suggestion] {
        RaceSuggestions.open(
            model.raceSuggestions,
            races: races,
            dismissed: model.settings.dismissedRaceSuggestions
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    ScreenTitle(ActivityTab.race.title)

                    if hasNextRace {
                        RaceCountdownCard()
                    } else {
                        addRaceCard
                    }

                    if let race = races.first, let result = model.raceResults[race.id] {
                        lastRaceTips(race, result)
                    }

                    if !model.racePredictions.isEmpty {
                        estimates
                    }

                    if model.trainingWeeks.contains(where: { $0.meters > 0 }) {
                        TrainingWeeksChart(
                            weeks: model.trainingWeeks,
                            goalMeters: model.settings.distanceGoalKm(for: .run, .weekly).map { $0 * 1000 },
                            metric: metric
                        )
                    }

                    if !suggestions.isEmpty {
                        suggestionList
                    }

                    pastRaces
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
                .padding(.top, 8)
            }
            .clearsTabBar()
            .background(Color(.systemGroupedBackground))
            .navigationTitle(ActivityTab.race.title)
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { await model.refresh() }
            // Runs again when a race is added or edited.
            .task(id: races) { await model.updateRaces() }
        }
    }

    private var addRaceCard: some View {
        NavigationLink {
            RaceGoalView(isNewRace: true)
        } label: {
            HStack(spacing: 12) {
                RaceSymbol()
                VStack(alignment: .leading, spacing: 2) {
                    Text(races.isEmpty ? String(localized: "Add a race") : String(localized: "Add your next race"))
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                    Text("Count down to it and see the pace your goal needs.")
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                RaceChevron()
            }
            .raceCard()
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func lastRaceTips(_ race: PastRace, _ result: RaceResult) -> some View {
        let tips = RaceTips.make(
            for: result,
            finishSeconds: model.finishSeconds(for: race) ?? result.elapsed,
            goalSeconds: race.goalSeconds
        ).filter { !$0.isStrength }
        if !tips.isEmpty {
            NavigationLink {
                RaceResultView(raceID: race.id)
            } label: {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("For your next race")
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                        Spacer(minLength: 0)
                        RaceChevron()
                    }
                    ForEach(tips, id: \.self) { tip in
                        RaceTipRow(tip: tip, metric: metric)
                    }
                }
                .raceCard()
            }
            .buttonStyle(.plain)
        }
    }

    private var estimates: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Estimated race times")
                .font(.headline)
            ForEach(model.racePredictions) { prediction in
                RacePredictionRow(prediction: prediction, metric: metric)
            }
        }
        .raceCard()
    }

    private var suggestionList: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Was this a race?")
                .font(.headline)
            ForEach(suggestions) { item in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.distance.title)
                            .font(.subheadline.weight(.semibold))
                        Text(item.start.formatted(.dateTime.day().month(.wide).year()))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Button("Not a race") {
                        withAnimation { _ = model.settings.dismissedRaceSuggestions.insert(item.start) }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                    Button("Add") {
                        withAnimation {
                            model.settings.savePastRace(PastRace(date: item.start, distance: item.distance))
                        }
                    }
                    .buttonStyle(.bordered)
                }
                .font(.subheadline.weight(.semibold))
            }
        }
        .raceCard()
    }

    private var pastRaces: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Past races")
                    .font(.headline)
                Spacer()
                NavigationLink {
                    PastRaceFormView(race: nil)
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
                .accessibilityLabel("Add a past race")
            }
            if races.isEmpty {
                Text("Your race moves here after race day. You can also add races you’ve already run.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(races) { race in
                NavigationLink {
                    RaceResultView(raceID: race.id)
                } label: {
                    pastRaceRow(race)
                }
                .buttonStyle(.plain)
            }
        }
        .raceCard()
    }

    private func pastRaceRow(_ race: PastRace) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(race.title(metric: metric))
                        .font(.subheadline.weight(.semibold))
                    if model.isBestRace(race) {
                        Image(systemName: "trophy.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                            .accessibilityLabel("Personal best")
                    }
                }
                Text(race.date.formatted(.dateTime.day().month(.abbreviated).year()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if let seconds = model.finishSeconds(for: race) {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(Formatters.duration(seconds))
                        .font(.headline.monospacedDigit())
                    if race.meters > 0 {
                        Text(Formatters.pace(secondsPerMeter: seconds / race.meters, metric: metric))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            } else if model.checkedRaces.contains(race.id) {
                Text("No result")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ProgressView()
            }
            RaceChevron()
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct RaceSymbol: View {
    var body: some View {
        Image(systemName: ActivityTab.race.symbol)
            .font(.title3.weight(.semibold))
            .foregroundStyle(Palette.race)
            .frame(width: 44, height: 44)
            .background(Palette.race.opacity(0.15), in: Circle())
            .accessibilityHidden(true)
    }
}

struct RaceChevron: View {
    var body: some View {
        Image(systemName: "chevron.forward")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color(uiColor: .tertiaryLabel))
            .accessibilityHidden(true)
    }
}

extension View {
    /// The rounded card behind each section of the Race screens.
    func raceCard() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
