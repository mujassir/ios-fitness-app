import Foundation

/// Nights in a row that met the sleep goal. A night is filed under the
/// morning it ends, and counts when its main sleep (not naps) reaches the
/// goal, as the Week view's Goal Met does.
///
/// Last night breaks the streak only once it's recorded and short. Until
/// Health has it (a Watch still syncing), a streak that ran through the night
/// before still stands.
struct SleepStreak: Equatable, Sendable {
    enum LastNight: Equatable, Sendable {
        /// Last night met the goal.
        case met
        /// Last night was recorded and fell short.
        case missed
        /// Nothing recorded for last night yet.
        case pending
    }

    /// Nights in a row up to last night.
    var current: Int
    /// Longest run of nights in the history given (at least `current`).
    var best: Int
    var lastNight: LastNight

    static let none = SleepStreak(current: 0, best: 0, lastNight: .pending)

    /// A night meets the goal when its sleep is within a minute of it.
    static func meets(_ night: SleepNight?, goalHours: Double) -> Bool {
        guard let night, night.hasSleep else { return false }
        return night.asleep >= goalHours * 3600 - 60
    }

    /// Works out the streak from nights keyed by the start of the day they
    /// end on. Earlier nights missing from `nights` count as not met.
    static func compute(
        nights: [Date: SleepNight],
        goalHours: Double,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> SleepStreak {
        guard goalHours > 0 else { return .none }
        var byDay: [Date: SleepNight] = [:]
        for (date, night) in nights {
            byDay[calendar.startOfDay(for: date)] = night
        }
        let todayStart = calendar.startOfDay(for: today)
        func met(_ day: Date) -> Bool { meets(byDay[day], goalHours: goalHours) }
        func dayBefore(_ day: Date) -> Date? { calendar.date(byAdding: .day, value: -1, to: day) }

        let lastNight: LastNight
        if met(todayStart) {
            lastNight = .met
        } else if byDay[todayStart]?.hasSleep == true {
            lastNight = .missed
        } else {
            lastNight = .pending
        }

        var current = 0
        if lastNight != .missed {
            current = lastNight == .met ? 1 : 0
            var day = dayBefore(todayStart)
            while let check = day, met(check) {
                current += 1
                day = dayBefore(check)
            }
        }

        var best = current
        var run = 0
        if var cursor = byDay.keys.filter({ $0 <= todayStart }).min() {
            while cursor <= todayStart {
                if met(cursor) {
                    run += 1
                    best = max(best, run)
                } else {
                    run = 0
                }
                guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
                cursor = next
            }
        }
        return SleepStreak(current: current, best: best, lastNight: lastNight)
    }
}
