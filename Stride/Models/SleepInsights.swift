import Foundation

/// How much sleep a night called for: the sleep goal, plus a little more
/// after an unusually active day, plus half of the recent sleep debt (up to
/// an hour), so debt is paid back over a few nights rather than all at once.
struct SleepNeed: Equatable, Sendable {
    /// The sleep goal.
    let baseline: TimeInterval
    /// Extra for the day before being more active than usual.
    let activity: TimeInterval
    /// Extra to pay back recent sleep debt.
    let debt: TimeInterval

    var total: TimeInterval { baseline + activity + debt }

    /// Most extra sleep asked for after an active day.
    static let maxActivity: TimeInterval = 30 * 60
    /// Share of the sleep debt asked back in one night.
    static let debtShare = 0.5
    /// Most of the sleep debt asked back in one night.
    static let maxDebt: TimeInterval = 60 * 60

    /// - Parameters:
    ///   - activeEnergy: active energy burned the day before the night.
    ///   - usualEnergy: the average active energy of the days before that.
    static func make(
        goalHours: Double,
        debtBefore: TimeInterval,
        activeEnergy: Double?,
        usualEnergy: Double?
    ) -> SleepNeed {
        var activity: TimeInterval = 0
        if let activeEnergy, let usualEnergy, usualEnergy > 0 {
            // Twice the usual energy asks for the full extra half hour.
            let above = activeEnergy / usualEnergy - 1
            activity = min(maxActivity, max(0, above * maxActivity))
        }
        return SleepNeed(
            baseline: goalHours * 3600,
            activity: (activity / 60).rounded() * 60,
            debt: (min(maxDebt, max(0, debtBefore) * debtShare) / 60).rounded() * 60
        )
    }
}

enum SleepInsights {
    /// How many nights the sleep debt looks back.
    static let debtWindow = 7
    /// How many earlier nights make up "usual" (typical ranges, comparisons).
    static let baselineWindow = 30

    /// Sleep debt after the night of `date`: over the last week, every night
    /// short of the goal adds to it and every night over the goal pays it
    /// back. Nights with no sleep recorded are skipped, since the Watch may
    /// just not have been worn. Naps count.
    static func debt(
        through date: Date,
        nights: [Date: SleepNight],
        goalHours: Double,
        calendar: Calendar = .current
    ) -> TimeInterval {
        let goal = goalHours * 3600
        let day = calendar.startOfDay(for: date)
        var debt: TimeInterval = 0
        for offset in stride(from: debtWindow - 1, through: 0, by: -1) {
            guard let night = calendar.date(byAdding: .day, value: -offset, to: day).flatMap({ nights[$0] }),
                  night.hasSleep else { continue }
            debt = max(0, debt + goal - night.totalAsleep)
        }
        return debt
    }

    /// What the night of `date` called for, from the goal, the debt going
    /// into it and how active the day before was.
    static func need(
        for date: Date,
        nights: [Date: SleepNight],
        days: [HealthDaySummary],
        goalHours: Double,
        calendar: Calendar = .current
    ) -> SleepNeed {
        let day = calendar.startOfDay(for: date)
        let dayBefore = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        let debtBefore = debt(through: dayBefore, nights: nights, goalHours: goalHours, calendar: calendar)

        let byDay = Dictionary(days.map { (calendar.startOfDay(for: $0.date), $0.calories) }, uniquingKeysWith: max)
        let energy = byDay[dayBefore].flatMap { $0 > 0 ? $0 : nil }
        let earlier = (1...28).compactMap { offset -> Double? in
            guard let past = calendar.date(byAdding: .day, value: -offset, to: dayBefore),
                  let value = byDay[past], value > 0 else { return nil }
            return value
        }
        let usual = earlier.count >= 7 ? earlier.reduce(0, +) / Double(earlier.count) : nil

        return SleepNeed.make(goalHours: goalHours, debtBefore: debtBefore, activeEnergy: energy, usualEnergy: usual)
    }

    /// Up to `baselineWindow` nights with sleep before the night of `date`.
    static func earlierNights(
        before date: Date,
        nights: [Date: SleepNight],
        calendar: Calendar = .current
    ) -> [SleepNight] {
        let day = calendar.startOfDay(for: date)
        let start = calendar.date(byAdding: .day, value: -baselineWindow, to: day) ?? day
        return nights.values
            .filter { $0.date >= start && $0.date < day && $0.hasSleep }
            .sorted { $0.date < $1.date }
    }

    /// The average of `value` over the earlier nights, or nil with fewer
    /// than three of them.
    static func usual(_ value: (SleepNight) -> TimeInterval, in earlier: [SleepNight]) -> TimeInterval? {
        guard earlier.count >= 3 else { return nil }
        return earlier.reduce(0) { $0 + value($1) } / Double(earlier.count)
    }

    /// The middle half (25th to 75th percentile) of a stage's share of the
    /// night over the earlier nights with stages, or nil with fewer than
    /// five of them.
    static func typicalShare(of stage: SleepStage, in earlier: [SleepNight]) -> ClosedRange<Double>? {
        let shares = earlier
            .filter { $0.hasStages && $0.inBed > 0 }
            .map { $0.duration(of: stage) / $0.inBed }
            .sorted()
        guard shares.count >= 5 else { return nil }
        return percentile(0.25, of: shares) ... percentile(0.75, of: shares)
    }

    /// A percentile of sorted values, interpolating between neighbours.
    static func percentile(_ p: Double, of sorted: [Double]) -> Double {
        guard let first = sorted.first else { return 0 }
        guard sorted.count > 1 else { return first }
        let position = p * Double(sorted.count - 1)
        let lower = Int(position.rounded(.down))
        let upper = min(lower + 1, sorted.count - 1)
        let fraction = position - Double(lower)
        return sorted[lower] + (sorted[upper] - sorted[lower]) * fraction
    }
}
