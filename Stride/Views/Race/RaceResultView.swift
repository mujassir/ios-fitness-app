import SwiftUI

extension RaceMovement {
    var title: String {
        switch self {
        case .run: ActivityKind.run.title
        case .jog: ActivityKind.jog.title
        case .walk: ActivityKind.walk.title
        case .stopped: String(localized: "Stopped")
        }
    }

    var symbol: String {
        switch self {
        case .run: ActivityKind.run.symbol
        case .jog: ActivityKind.jog.symbol
        case .walk: ActivityKind.walk.symbol
        case .stopped: "pause.fill"
        }
    }

    var color: Color {
        switch self {
        case .run: ActivityKind.run.color
        case .jog: ActivityKind.jog.color
        case .walk: ActivityKind.walk.color
        case .stopped: Color.secondary.opacity(0.5)
        }
    }
}

/// One past race: the finish time, how it was run, jogged and walked, what to
/// work on next, and its splits.
struct RaceResultView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let raceID: PastRace.ID

    private var metric: Bool { model.settings.usesMetric }

    var body: some View {
        if let race = model.settings.pastRaces.first(where: { $0.id == raceID }) {
            content(race, result: model.raceResults[raceID])
        } else {
            // Removed from its form: go back to the Race tab.
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
                .onAppear { dismiss() }
        }
    }

    private func content(_ race: PastRace, result: RaceResult?) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                header(race, result: result)
                if let result {
                    tiles(result, finishSeconds: model.finishSeconds(for: race) ?? result.elapsed)
                    movement(result)
                    tips(race, result: result)
                    halves(result)
                    splits(result)
                } else if model.checkedRaces.contains(race.id) {
                    noResult(race)
                } else {
                    ProgressView("Reading Health…")
                        .padding(40)
                }
            }
            .padding(20)
        }
        .clearsTabBar()
        .background(Color(.systemGroupedBackground))
        .navigationTitle(race.title(metric: metric))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let result, let seconds = model.finishSeconds(for: race) {
                    ShareCardButton(content: ShareCards.race(race, result: result, finishSeconds: seconds, metric: metric))
                        .labelStyle(.iconOnly)
                }
                NavigationLink("Edit") {
                    PastRaceFormView(race: race)
                }
            }
        }
        .task(id: race) { await model.updateRaces() }
    }

    // MARK: Time

    private func header(_ race: PastRace, result: RaceResult?) -> some View {
        VStack(spacing: 8) {
            Text(race.date.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let seconds = model.finishSeconds(for: race) {
                Text(Formatters.duration(seconds))
                    .font(.system(size: 48, weight: .bold, design: .rounded).monospacedDigit())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(race.officialSeconds == nil ? String(localized: "Time from Apple Health") : String(localized: "Official time"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let goal = race.goalSeconds {
                    Text(goalText(seconds: seconds, goal: goal))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(seconds <= goal ? Color.green : Color.secondary)
                }
            }
            if model.isBestRace(race) {
                Label("Personal best", systemImage: "trophy.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .raceCard()
    }

    private func goalText(seconds: TimeInterval, goal: TimeInterval) -> String {
        let difference = Formatters.duration(abs(seconds - goal))
        return seconds <= goal
            ? String(localized: "\(difference) inside your goal")
            : String(localized: "\(difference) over your goal")
    }

    private func noResult(_ race: PastRace) -> some View {
        ContentUnavailableView(
            String(localized: "No race found in Health"),
            systemImage: ActivityTab.race.symbol,
            description: Text("There’s no \(Formatters.distance(race.meters, metric: metric)) of running or walking on this day. Check the date and distance, or tap Edit to add your official time.")
        )
        .raceCard()
    }

    private func tiles(_ result: RaceResult, finishSeconds: TimeInterval) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            MetricTile(
                title: String(localized: "Steps"),
                value: Formatters.steps(result.steps),
                unit: String(localized: "steps"),
                symbol: "shoeprints.fill"
            )
            MetricTile(
                title: String(localized: "Avg pace"),
                value: Formatters.paceValue(secondsPerMeter: finishSeconds / result.meters, metric: metric),
                unit: Formatters.paceUnit(metric: metric),
                symbol: "speedometer"
            )
            MetricTile(
                title: String(localized: "Energy"),
                value: Formatters.calories(result.calories),
                unit: Formatters.energyUnit,
                symbol: "flame.fill"
            )
            MetricTile(
                title: String(localized: "Measured"),
                value: Formatters.distanceValue(result.measuredMeters, metric: metric),
                unit: Formatters.distanceUnit(result.measuredMeters, metric: metric),
                symbol: "point.bottomleft.forward.to.point.topright.scurvepath"
            )
        }
    }

    // MARK: Movement

    private func movement(_ result: RaceResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How you moved")
                .font(.headline)

            GeometryReader { proxy in
                HStack(spacing: 0) {
                    ForEach(result.segments) { segment in
                        Rectangle()
                            .fill(segment.movement.color)
                            .frame(width: proxy.size.width * segment.duration / max(result.elapsed, 1))
                    }
                }
            }
            .frame(height: 28)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            // The rows below say the same in words.
            .accessibilityHidden(true)

            HStack {
                Text("Start")
                Spacer()
                Text("Finish")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)

            ForEach(result.parts.filter { $0.duration >= 1 }) { part in
                HStack(spacing: 12) {
                    Image(systemName: part.movement.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(part.movement.color)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(part.movement.title)
                            .font(.subheadline.weight(.semibold))
                        if part.movement != .stopped {
                            Text("\(Formatters.steps(Int(part.steps.rounded()))) steps")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        if part.movement == .stopped {
                            Text(Formatters.duration(part.duration))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                        } else {
                            Text(Formatters.distance(part.meters, metric: metric))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                            Text(Formatters.duration(part.duration))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .raceCard()
    }

    // MARK: Tips

    @ViewBuilder
    private func tips(_ race: PastRace, result: RaceResult) -> some View {
        let all = RaceTips.make(
            for: result,
            finishSeconds: model.finishSeconds(for: race) ?? result.elapsed,
            goalSeconds: race.goalSeconds
        )
        let improve = all.filter { !$0.isStrength }
        let good = all.filter(\.isStrength)
        if !all.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                if !improve.isEmpty {
                    Text("Work on next")
                        .font(.headline)
                    ForEach(improve, id: \.self) { RaceTipRow(tip: $0, metric: metric) }
                }
                if !good.isEmpty {
                    Text("Went well")
                        .font(.headline)
                    ForEach(good, id: \.self) { RaceTipRow(tip: $0, metric: metric) }
                }
                Text("General guidance from your own numbers, not medical advice.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .raceCard()
        }
    }

    // MARK: Splits

    private func halves(_ result: RaceResult) -> some View {
        HStack(spacing: 12) {
            MetricTile(title: String(localized: "First half"), value: Formatters.duration(result.firstHalf), unit: "")
            MetricTile(title: String(localized: "Second half"), value: Formatters.duration(result.secondHalf), unit: "")
        }
    }

    /// Every 5 km (or miles) in a race over 10 km, every one in a shorter race.
    private func splits(_ result: RaceResult) -> some View {
        let unit = metric ? 1000 : PersonalBests.mile
        let splits = result.splits(unitMeters: result.meters > 10_100 ? unit * 5 : unit)
        let slowest = splits.map(\.secondsPerMeter).max() ?? 1
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Splits")
                    .font(.headline)
                Spacer()
                Text(Formatters.paceUnit(metric: metric))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            ForEach(splits) { split in
                HStack(spacing: 12) {
                    Text(Formatters.distance(split.endMeters, metric: metric))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .frame(width: 84, alignment: .leading)
                    Text(Formatters.duration(split.duration))
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 64, alignment: .leading)
                    GeometryReader { proxy in
                        Capsule()
                            .fill(Palette.race.opacity(0.6))
                            .frame(width: max(4, proxy.size.width * split.secondsPerMeter / max(slowest, 0.001)))
                    }
                    .frame(height: 8)
                    .accessibilityHidden(true)
                    Text(Formatters.paceValue(secondsPerMeter: split.secondsPerMeter, metric: metric))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .frame(width: 52, alignment: .trailing)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityElement(children: .combine)
            }
        }
        .raceCard()
    }
}

/// One tip: what the race shows, and what to try.
struct RaceTipRow: View {
    let tip: RaceTip
    let metric: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: tip.isStrength ? "checkmark.circle.fill" : "arrow.up.forward.circle.fill")
                .font(.title3)
                .foregroundStyle(tip.isStrength ? Color.green : Palette.race)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(tip.headline(metric: metric))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                if let advice = tip.advice(metric: metric) {
                    Text(advice)
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

extension RaceTip {
    func headline(metric: Bool) -> String {
        switch self {
        case .slowerSecondHalf(let seconds, _, _):
            String(localized: "Your second half was \(Formatters.duration(seconds)) slower")
        case .lateWalking(let meters, let from):
            String(localized: "You walked \(Formatters.distance(meters, metric: metric)) after \(Formatters.distance(from, metric: metric))")
        case .longStops(let seconds):
            String(localized: "Stops took \(Formatters.duration(seconds))")
        case .tempoDrop(let early, let late):
            String(localized: "Your tempo fell from \(Formatters.tempoValue(early)) to \(Formatters.tempo(late))")
        case .metGoal:
            String(localized: "You met your goal time")
        case .fasterSecondHalf(let seconds):
            String(localized: "Your second half was \(Formatters.duration(seconds)) faster")
        case .evenPace:
            String(localized: "Even pace from start to finish")
        case .steadyTempo(let perMinute):
            String(localized: "Your tempo stayed steady at \(Formatters.tempo(perMinute))")
        case .fewStops:
            String(localized: "You hardly stopped at all")
        }
    }

    /// What to try next time; nil for what went well.
    func advice(metric: Bool) -> String? {
        switch self {
        case .slowerSecondHalf(_, let started, let even):
            String(localized: "You started at \(Formatters.pace(secondsPerMeter: started, metric: metric)). Starting near \(Formatters.pace(secondsPerMeter: even, metric: metric)) gives the same finish with an easier second half.")
        case .lateWalking:
            String(localized: "Try short, planned walk breaks from the start, and make your long runs a little longer over the weeks.")
        case .longStops:
            String(localized: "Plan where you’ll stop, and walk through the water stations instead of standing.")
        case .tempoDrop:
            String(localized: "Shorter, quicker steps help when you’re tired. Practise them at the end of your long runs.")
        case .metGoal, .fasterSecondHalf, .evenPace, .steadyTempo, .fewStops:
            nil
        }
    }
}

extension ShareCards {
    /// A past race: finish time, distance, pace, steps and how it was moved.
    static func race(_ race: PastRace, result: RaceResult, finishSeconds: TimeInterval, metric: Bool) -> ShareCardContent {
        ShareCardContent(
            title: race.title(metric: metric),
            subtitle: race.date.formatted(.dateTime.weekday(.wide).day().month(.wide).year()),
            symbol: ActivityTab.race.symbol,
            tint: Palette.race,
            headline: .init(label: String(localized: "Time"), value: Formatters.duration(finishSeconds), unit: ""),
            stats: [
                .init(
                    label: String(localized: "Distance"),
                    value: Formatters.distanceValue(result.meters, metric: metric),
                    unit: Formatters.distanceUnit(result.meters, metric: metric)
                ),
                .init(
                    label: String(localized: "Pace"),
                    value: Formatters.paceValue(secondsPerMeter: finishSeconds / result.meters, metric: metric),
                    unit: Formatters.paceUnit(metric: metric)
                ),
                .init(label: String(localized: "Steps"), value: Formatters.steps(result.steps), unit: ""),
                .init(label: String(localized: "Energy"), value: Formatters.calories(result.calories), unit: Formatters.energyUnit)
            ],
            lines: result.parts.filter { $0.movement != .stopped && $0.meters >= 1 }.map {
                "\($0.movement.title) · \(Formatters.distance($0.meters, metric: metric)) · \(Formatters.duration($0.duration))"
            }
        )
    }
}
