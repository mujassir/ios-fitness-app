import Foundation

/// What a race shows about pacing, walking, stops and tempo: what went well
/// and what to work on next. Fixed rules on the race's own numbers, worked
/// out on the phone.
enum RaceTip: Hashable, Sendable {
    // To work on
    /// The second half took `seconds` longer. `started` is the first half's
    /// pace and `even` the pace that would have given the same finish.
    case slowerSecondHalf(seconds: TimeInterval, started: Double, even: Double)
    /// Walking came mostly late: `meters` of it after `from`.
    case lateWalking(meters: Double, from: Double)
    case longStops(seconds: TimeInterval)
    /// Running and jogging tempo (steps a minute), early and late in the race.
    case tempoDrop(early: Double, late: Double)

    // Went well
    case metGoal(seconds: TimeInterval)
    case fasterSecondHalf(seconds: TimeInterval)
    case evenPace
    case steadyTempo(perMinute: Double)
    case fewStops

    var isStrength: Bool {
        switch self {
        case .slowerSecondHalf, .lateWalking, .longStops, .tempoDrop: false
        case .metGoal, .fasterSecondHalf, .evenPace, .steadyTempo, .fewStops: true
        }
    }
}

enum RaceTips {
    static let maxImprovements = 3
    static let maxStrengths = 2

    /// The second half counts as slower from 5% over the first.
    static let slowerHalfShare = 0.05
    static let evenHalfShare = 0.02
    /// Walking this share of the race after `lateFrom` is worth a tip.
    static let lateWalkShare = 0.05
    static let lateFrom = 0.6
    /// Stops from 3 minutes and 2% of the race's time.
    static let longStopSeconds: TimeInterval = 180
    static let longStopShare = 0.02
    static let fewStopsSeconds: TimeInterval = 60
    static let tempoDropShare = 0.05
    static let steadyTempoShare = 0.02
    /// Below this distance the race is too short to say much about pacing.
    static let minMeters = 3000.0

    /// What to work on first (up to three), then what went well (up to two).
    /// `finishSeconds` is the official time when there is one.
    static func make(
        for result: RaceResult,
        finishSeconds: TimeInterval,
        goalSeconds: TimeInterval?
    ) -> [RaceTip] {
        var improve: [RaceTip] = []
        var good: [RaceTip] = []

        if let goalSeconds, goalSeconds > 0, finishSeconds <= goalSeconds {
            good.append(.metGoal(seconds: goalSeconds - finishSeconds))
        }
        guard result.meters >= minMeters, result.firstHalf > 0 else { return good }

        if let tip = lateWalking(result) { improve.append(tip) }

        let difference = result.secondHalf - result.firstHalf
        let change = difference / result.firstHalf
        if change >= slowerHalfShare {
            improve.append(.slowerSecondHalf(
                seconds: difference,
                started: result.firstHalf / (result.meters / 2),
                even: result.elapsed / result.meters
            ))
        } else if change <= -evenHalfShare {
            good.append(.fasterSecondHalf(seconds: -difference))
        } else if change <= evenHalfShare {
            good.append(.evenPace)
        }

        let stopped = result.part(.stopped).duration
        if stopped >= max(longStopSeconds, result.elapsed * longStopShare) {
            improve.append(.longStops(seconds: stopped))
        }

        if let (early, late) = tempo(result) {
            let drop = (early - late) / early
            if drop >= tempoDropShare {
                improve.append(.tempoDrop(early: early, late: late))
            } else if abs(drop) <= steadyTempoShare {
                good.append(.steadyTempo(perMinute: (early + late) / 2))
            }
        }

        if stopped < fewStopsSeconds, result.meters >= 10_000 {
            good.append(.fewStops)
        }

        return Array(improve.prefix(maxImprovements)) + Array(good.prefix(maxStrengths))
    }

    /// Walking that starts once the race gets hard. Someone who walks much of
    /// the race, or takes walk breaks from the start, gets no tip.
    private static func lateWalking(_ result: RaceResult) -> RaceTip? {
        let boundary = result.meters * lateFrom
        var covered = 0.0
        var early = 0.0
        var late = 0.0
        var from: Double?
        for piece in result.pieces {
            if piece.movement == .walk {
                if covered < boundary {
                    early += piece.meters
                } else {
                    late += piece.meters
                    from = from ?? covered
                }
            }
            covered += piece.meters
        }
        let lateShare = late / (result.meters * (1 - lateFrom))
        let earlyShare = early / boundary
        guard let from, late >= result.meters * lateWalkShare, lateShare >= earlyShare * 3 else { return nil }
        return .lateWalking(meters: late, from: from)
    }

    /// Average steps a minute while running or jogging in the first and last
    /// third, or nil without enough of either (10 minutes, or half the third).
    private static func tempo(_ result: RaceResult) -> (early: Double, late: Double)? {
        let third = result.meters / 3
        var early = (steps: 0.0, time: 0.0)
        var late = (steps: 0.0, time: 0.0)
        var covered = 0.0
        for piece in result.pieces {
            let middle = covered + piece.meters / 2
            covered += piece.meters
            guard piece.movement == .run || piece.movement == .jog, piece.steps > 0 else { continue }
            if middle <= third {
                early.steps += piece.steps
                early.time += piece.duration
            } else if middle >= third * 2 {
                late.steps += piece.steps
                late.time += piece.duration
            }
        }
        let needed = min(600, result.elapsed / 6)
        guard early.time >= needed, late.time >= needed else { return nil }
        return (early.steps / early.time * 60, late.steps / late.time * 60)
    }
}
