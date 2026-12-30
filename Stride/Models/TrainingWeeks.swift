import Foundation

/// One week of running for the Running tab's Week chart.
struct TrainingWeek: Identifiable, Equatable, Sendable {
    /// The week's first day (Sunday, as in Stats).
    let start: Date
    var meters: Double = 0
    /// The longest Running session that week.
    var longestMeters: Double = 0
    var runs: Int = 0
    /// Runs and jogs together, for the training plan: many people train for
    /// a race at a pace RunCheck sorts as jogging.
    var trainingMeters: Double = 0
    var longestTrainingMeters: Double = 0
    var trainingSessions: Int = 0

    var id: Date { start }
}

/// Weekly Running distance and long run over the training block. The chart
/// counts only sessions RunCheck sorts as Running; the plan counts jogs too.
enum TrainingWeeks {
    static let defaultWeeks = 12
    static let maxWeeks = 20

    /// How many weeks to show: 12, or back to when the race was added (up to 20).
    static func weekCount(race: RaceGoal?, now: Date = .now, calendar: Calendar = StatsPeriod.sundayCalendar) -> Int {
        guard let race else { return defaultWeeks }
        let thisWeek = StatsPeriod.startOfWeek(containing: now, calendar: calendar)
        let raceWeek = StatsPeriod.startOfWeek(containing: race.createdAt, calendar: calendar)
        let weeks = (calendar.dateComponents([.day], from: raceWeek, to: thisWeek).day ?? 0) / 7 + 1
        return min(max(weeks, defaultWeeks), maxWeeks)
    }

    /// The first day of the oldest week shown.
    static func firstWeekStart(weeks: Int, now: Date = .now, calendar: Calendar = StatsPeriod.sundayCalendar) -> Date {
        let thisWeek = StatsPeriod.startOfWeek(containing: now, calendar: calendar)
        return calendar.date(byAdding: .day, value: -7 * (weeks - 1), to: thisWeek) ?? thisWeek
    }

    /// `weeks` weeks ending with this one, oldest first. `sessions` should be
    /// every session (short ones too), as the Week ring adds them all up.
    static func compute(
        sessions: [HealthActivitySession],
        weeks: Int = defaultWeeks,
        now: Date = .now,
        calendar: Calendar = StatsPeriod.sundayCalendar
    ) -> [TrainingWeek] {
        let first = firstWeekStart(weeks: weeks, now: now, calendar: calendar)
        var result: [TrainingWeek] = (0..<weeks).compactMap { index in
            calendar.date(byAdding: .day, value: 7 * index, to: first).map { TrainingWeek(start: $0) }
        }
        for session in sessions where session.kind != .walk && session.start >= first {
            let week = StatsPeriod.startOfWeek(containing: session.start, calendar: calendar)
            guard let index = result.firstIndex(where: { $0.start == week }) else { continue }
            result[index].trainingMeters += session.distanceMeters
            result[index].longestTrainingMeters = max(result[index].longestTrainingMeters, session.distanceMeters)
            result[index].trainingSessions += 1
            guard session.kind == .run else { continue }
            result[index].meters += session.distanceMeters
            result[index].longestMeters = max(result[index].longestMeters, session.distanceMeters)
            result[index].runs += 1
        }
        return result
    }
}
