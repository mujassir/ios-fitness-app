import Foundation

/// Days in a row that met the daily step goal (issue #22). Shared by the app
/// and the widgets.
///
/// Today never breaks a streak: until the day ends, a streak that ran through
/// yesterday is still current. Today adds a day once the goal is met.
struct StepStreak: Codable, Equatable, Sendable {
    /// Days in a row up to today (today counted only once it's met).
    var current: Int
    /// Longest run of days in the history given (at least `current`).
    var best: Int
    /// True when today has already met the goal.
    var todayMet: Bool

    static let none = StepStreak(current: 0, best: 0, todayMet: false)

    /// Works out the streak from daily step totals keyed by any time in the
    /// day. Days missing from `stepsByDay` count as not met.
    static func compute(
        stepsByDay: [Date: Int],
        goal: Int,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> StepStreak {
        guard goal > 0 else { return .none }
        var steps: [Date: Int] = [:]
        for (date, count) in stepsByDay {
            steps[calendar.startOfDay(for: date), default: 0] += count
        }
        let todayStart = calendar.startOfDay(for: today)
        func met(_ day: Date) -> Bool { (steps[day] ?? 0) >= goal }
        func dayBefore(_ day: Date) -> Date? { calendar.date(byAdding: .day, value: -1, to: day) }

        let todayMet = met(todayStart)
        var current = todayMet ? 1 : 0
        var day = dayBefore(todayStart)
        while let check = day, met(check) {
            current += 1
            day = dayBefore(check)
        }

        var best = current
        var run = 0
        if var cursor = steps.keys.filter({ $0 <= todayStart }).min() {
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
        return StepStreak(current: current, best: best, todayMet: todayMet)
    }
}

/// The step streak as the app last saw it, for the widgets. The widget may
/// draw on a later day than the app wrote it, so it works out what still
/// holds on that day.
struct WidgetStreak: Codable, Equatable, Sendable {
    /// Start of the day the app worked the streak out on.
    var asOf: Date
    var streak: StepStreak

    /// The current streak on `date`. The day after `asOf`, a streak whose
    /// last day was met still stands (today hasn't ended); a later day, or an
    /// unmet `asOf` day, means it's broken.
    func current(on date: Date, calendar: Calendar = .current) -> Int {
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: asOf),
            to: calendar.startOfDay(for: date)
        ).day ?? 0
        switch days {
        case ...0: return streak.current
        case 1: return streak.todayMet ? streak.current : 0
        default: return 0
        }
    }

    /// True when the goal is already met on `date` (only known on `asOf`).
    func todayMet(on date: Date, calendar: Calendar = .current) -> Bool {
        calendar.isDate(asOf, inSameDayAs: date) && streak.todayMet
    }
}
