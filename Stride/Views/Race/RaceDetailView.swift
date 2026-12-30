import SwiftUI

/// The race being trained for: countdown, stage, this week's progress, the
/// whole plan, the preparation guide and registration.
struct RaceDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private var metric: Bool { model.settings.usesMetric }

    var body: some View {
        Group {
            if let race = model.settings.activeRace {
                content(race)
            } else {
                Color.clear
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Race")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink("Edit") { RaceGoalView() }
            }
        }
        // Removed from the edit screen: there's nothing left to show here.
        .onAppear { if model.settings.activeRace == nil { dismiss() } }
        .task { await model.updateTrainingWeeks() }
    }

    private func content(_ race: RaceGoal) -> some View {
        let weeks = race.plan?.weeks(raceDate: race.date, raceMeters: race.meters) ?? []
        let thisWeek = StatsPeriod.startOfWeek(containing: .now)
        let current = weeks.last { $0.start <= thisWeek }
        return ScrollView {
            VStack(spacing: 20) {
                header(race)
                if race.daysToGo() >= 0 {
                    if let current, let plan = race.plan {
                        stageCard(current)
                        weekCard(current, plan: plan)
                    } else {
                        noPlanCard
                    }
                }
                if !weeks.isEmpty { planCard(weeks, current: current, race: race) }
                guideCard(race)
                if let event = race.event { eventCard(event, race: race) }
                Text("General tips, not medical advice. Check with a doctor before training if you have a health condition, and stop if something hurts.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(20)
        }
        .clearsTabBar()
    }

    // MARK: Header

    private func header(_ race: RaceGoal) -> some View {
        let estimate = RacePredictions.estimate(meters: race.meters, from: model.racePredictions)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                RaceIcon(name: race.icon, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(race.title(metric: metric))
                        .font(.title2.bold())
                    Text(race.text(race.date, .dateTime.weekday(.wide).day().month(.wide)))
                        .foregroundStyle(.secondary)
                    Text(Formatters.plannedDistance(race.meters, metric: metric))
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }
            .accessibilityElement(children: .combine)

            HStack(alignment: .top, spacing: 12) {
                if race.daysToGo() > 0 {
                    figure(String(localized: "Days to go"), race.daysToGo().formatted())
                }
                if let goal = race.goalSeconds {
                    figure(String(localized: "Goal time"), Formatters.duration(goal))
                }
                if let estimate {
                    figure(String(localized: "Estimate"), Formatters.duration(estimate))
                }
            }
        }
        .raceCard()
    }

    private func figure(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold).monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Plan

    private func stageCard(_ week: TrainingPlan.Week) -> some View {
        let stages = TrainingPlan.Stage.allCases
        let position = stages.firstIndex(of: week.stage) ?? 0
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(Array(stages.enumerated()), id: \.element) { index, _ in
                    Capsule()
                        .fill(index <= position ? ActivityKind.run.color : Color.secondary.opacity(0.2))
                        .frame(height: 6)
                }
            }
            .accessibilityHidden(true)
            Text("Stage \(position + 1) of \(stages.count): \(week.stage.title)")
                .font(.headline)
            Text(week.stage.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .raceCard()
    }

    private func weekCard(_ week: TrainingPlan.Week, plan: TrainingPlan) -> some View {
        let done = model.trainingWeeks.first { $0.start == week.start }
        return VStack(alignment: .leading, spacing: 14) {
            Text("This week")
                .font(.headline)
            progress(String(localized: "Distance"), done: done?.trainingMeters ?? 0, target: week.targetMeters)
            if week.longRunMeters > 0 {
                progress(String(localized: "Long run"), done: done?.longestTrainingMeters ?? 0, target: week.longRunMeters)
            }
            LabeledContent("Runs") {
                Text("\(done?.trainingSessions ?? 0) of \(plan.runDays.count)")
                    .monospacedDigit()
            }
            .font(.subheadline)
            Text("Runs and jogs both count. If you miss one, carry on with the plan instead of catching up.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .raceCard()
    }

    private func progress(_ title: String, done: Double, target: Double) -> some View {
        ProgressView(value: min(done, target), total: max(target, 1)) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Formatters.distance(done, metric: metric)) of \(Formatters.plannedDistance(target, metric: metric))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
        }
        .tint(ActivityKind.run.color)
    }

    private var noPlanCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("No training plan yet")
                .font(.headline)
            Text("Turn one on to get a target for each week up to race day.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            NavigationLink("Add a plan") { RaceGoalView() }
                .buttonStyle(.borderedProminent)
        }
        .raceCard()
    }

    private func planCard(_ weeks: [TrainingPlan.Week], current: TrainingPlan.Week?, race: RaceGoal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your plan")
                .font(.headline)
            ForEach(weeks) { week in
                let isCurrent = week.id == current?.id
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Week of \(race.text(week.start, .dateTime.day().month(.abbreviated)))")
                            .font(.subheadline.weight(isCurrent ? .bold : .regular))
                        Text(week.stage.title)
                            .font(.caption)
                            .foregroundStyle(isCurrent ? ActivityKind.run.color : .secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Formatters.plannedDistance(week.targetMeters, metric: metric))
                            .font(.subheadline.weight(isCurrent ? .bold : .regular).monospacedDigit())
                        if week.longRunMeters > 0 {
                            Text("Long run \(Formatters.plannedDistance(week.longRunMeters, metric: metric))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Plus the race")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                if week.id != weeks.last?.id { Divider() }
            }
        }
        .raceCard()
    }

    // MARK: Guide

    private func guideCard(_ race: RaceGoal) -> some View {
        let checked = Set(race.checkedGuideItems ?? [])
        return VStack(alignment: .leading, spacing: 18) {
            Text("Preparation guide")
                .font(.headline)
            ForEach(RaceGuide.sections) { section in
                VStack(alignment: .leading, spacing: 10) {
                    Label {
                        Text(section.title)
                    } icon: {
                        Image(systemName: section.symbol)
                            .foregroundStyle(ActivityKind.run.color)
                    }
                    .font(.subheadline.weight(.semibold))
                    ForEach(section.items) { item in
                        let isOn = checked.contains(item.id)
                        Button {
                            toggle(item.id)
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isOn ? ActivityKind.run.color : .secondary)
                                Text(item.text)
                                    .multilineTextAlignment(.leading)
                                    .foregroundStyle(isOn ? .secondary : .primary)
                                Spacer(minLength: 0)
                            }
                            .font(.subheadline)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
            }
        }
        .raceCard()
    }

    private func toggle(_ id: String) {
        guard var race = model.settings.raceGoal else { return }
        var checked = race.checkedGuideItems ?? []
        if let index = checked.firstIndex(of: id) {
            checked.remove(at: index)
        } else {
            checked.append(id)
        }
        race.checkedGuideItems = checked
        model.settings.raceGoal = race
    }

    // MARK: Registration

    private func eventCard(_ event: RaceEvent, race: RaceGoal) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Registration")
                .font(.headline)
            Toggle("I've registered", isOn: Binding(
                get: { model.settings.raceGoal?.isRegistered ?? false },
                set: { model.settings.raceGoal?.isRegistered = $0 }
            ))
            if race.isRegistered != true, let url = event.registrationURL {
                link("Register with the organiser", url)
            }
            link("Event page", event.localizedInfoURL)
            if let url = event.option(for: race.distance)?.guideURL {
                link("Organiser's training guide (PDF)", url)
            }
            RaceEventNote()
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .raceCard()
    }

    private func link(_ title: LocalizedStringKey, _ url: URL) -> some View {
        Link(destination: url) {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "arrow.up.forward")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Shown wherever RunCheck links to an organiser, in the style around it.
struct RaceEventNote: View {
    var body: some View {
        Text("Links open in your browser. RunCheck isn't affiliated with the organiser. Check places, prices, dates and start times on their site.")
            .fixedSize(horizontal: false, vertical: true)
    }
}

private extension View {
    func raceCard() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
