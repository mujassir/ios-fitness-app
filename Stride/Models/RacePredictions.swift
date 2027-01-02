import Foundation

/// An estimated finish time at a race distance, from a recent best effort.
struct RacePrediction: Identifiable, Equatable, Sendable {
    let distance: RaceGoal.Distance
    let seconds: TimeInterval
    /// The effort it's worked out from: its distance, time and the session's start.
    let sourceMeters: Double
    let sourceSeconds: TimeInterval
    let sourceDate: Date

    var id: RaceGoal.Distance { distance }

    /// The race distance of the effort it's worked out from.
    var sourceDistance: RaceGoal.Distance {
        RacePredictions.targets.first { $0.meters == sourceMeters } ?? .custom
    }
}

/// Estimated 5 km, 10 km, half and marathon times from the last 8 weeks of
/// runs and jogs, with Riegel's formula: T2 = T1 × (D2 / D1)^1.06. An
/// estimate only: it assumes training for the distance.
enum RacePredictions {
    static let exponent = 1.06
    static let windowDays = 56
    /// Efforts shorter than this say too little about a race.
    static let minSourceMeters = 5000.0
    /// A marathon estimate needs an effort at least this long.
    static let minMarathonSourceMeters = 10_000.0
    static let targets: [RaceGoal.Distance] = [.fiveK, .tenK, .half, .marathon]

    /// An estimate for any distance (a custom race) from the effort behind
    /// `predictions` that's closest to it. Nil when none can be used.
    static func estimate(meters: Double, from predictions: [RacePrediction]) -> TimeInterval? {
        guard meters > 0 else { return nil }
        if let exact = predictions.first(where: { $0.distance.meters == meters }) { return exact.seconds }
        let needed = meters > PersonalBests.halfMarathon ? minMarathonSourceMeters : minSourceMeters
        let sources = predictions.filter { $0.sourceMeters >= needed }
        guard let source = sources.min(by: {
            abs(log(meters / $0.sourceMeters)) < abs(log(meters / $1.sourceMeters))
        }) else { return nil }
        return riegel(seconds: source.sourceSeconds, from: source.sourceMeters, to: meters)
    }

    static func riegel(seconds: TimeInterval, from sourceMeters: Double, to targetMeters: Double) -> TimeInterval {
        seconds * pow(targetMeters / sourceMeters, exponent)
    }

    /// The best effort at each race distance (5 km to marathon) in `sessions`
    /// from the window before `now`: its distance, time and date.
    static func efforts(
        sessions: [HealthActivitySession],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [(meters: Double, seconds: TimeInterval, date: Date)] {
        let from = calendar.date(byAdding: .day, value: -windowDays, to: calendar.startOfDay(for: now)) ?? now
        let recent = sessions.filter { $0.kind != .walk && $0.start >= from && $0.start <= now }
        return targets.compactMap { target in
            guard let meters = target.meters else { return nil }
            var best: (meters: Double, seconds: TimeInterval, date: Date)?
            for session in recent {
                guard let time = PersonalBests.fastestTime(over: meters, in: session) else { continue }
                if best == nil || time < best!.seconds {
                    best = (meters, time, session.start)
                }
            }
            return best
        }
    }

    /// A prediction for each race distance that has a usable effort: the one
    /// closest in distance (Riegel gets less reliable the further it reaches).
    static func compute(
        sessions: [HealthActivitySession],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [RacePrediction] {
        let efforts = efforts(sessions: sessions, now: now, calendar: calendar)
            .filter { $0.meters >= minSourceMeters }
        return targets.compactMap { target in
            guard let targetMeters = target.meters else { return nil }
            let usable = efforts.filter {
                target != .marathon || $0.meters >= minMarathonSourceMeters
            }
            guard let source = usable.min(by: {
                abs(log(targetMeters / $0.meters)) < abs(log(targetMeters / $1.meters))
            }) else { return nil }
            return RacePrediction(
                distance: target,
                seconds: riegel(seconds: source.seconds, from: source.meters, to: targetMeters),
                sourceMeters: source.meters,
                sourceSeconds: source.seconds,
                sourceDate: source.date
            )
        }
    }
}
