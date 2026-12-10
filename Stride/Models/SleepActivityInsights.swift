import Foundation

/// One link between sleep and movement found in the person's own data
/// (issue #39), such as sleeping longer after days at the step goal.
struct SleepActivityInsight: Identifiable, Equatable, Sendable {
    enum Kind: String, Sendable {
        /// Sleep the night after days at the step goal, against other days.
        case sleepAfterStepGoal
        /// Steps the day after nights at the sleep goal, against other nights.
        case stepsAfterSleepGoal
        /// Run and jog speed after nights at the sleep goal, against others.
        case speedAfterSleepGoal
    }

    let kind: Kind
    /// Minutes of sleep, steps, or km/h, depending on the kind. Positive
    /// when the goal group is higher.
    let difference: Double
    /// The difference as a share of the other group's average.
    let relative: Double
    /// Days, nights or sessions in the goal group and in the other group.
    let goalCount: Int
    let otherCount: Int

    var id: Kind { kind }
}

enum SleepActivityInsights {
    /// Fewest days or nights in each group before a comparison is shown.
    static let minDays = 5
    /// Fewest runs and jogs in each group.
    static let minSessions = 3
    /// Smallest differences worth showing.
    static let minSleepMinutes = 10.0
    static let minStepsShare = 0.08
    static let minSpeedShare = 0.02

    /// The insights the data supports, strongest first.
    ///
    /// - Parameters:
    ///   - nights: nights keyed by the start of the day they end on.
    ///   - days: daily totals. Today is left out, since it isn't over.
    ///   - sessions: listed sessions, for run and jog speed.
    static func compute(
        nights: [Date: SleepNight],
        days: [HealthDaySummary],
        sessions: [HealthActivitySession],
        stepGoal: Int,
        sleepGoalHours: Double,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> [SleepActivityInsight] {
        let todayStart = calendar.startOfDay(for: today)
        let pastDays = days
            .map { HealthDaySummary(
                date: calendar.startOfDay(for: $0.date),
                steps: $0.steps,
                distanceMeters: $0.distanceMeters,
                calories: $0.calories,
                exerciseSeconds: $0.exerciseSeconds
            ) }
            .filter { $0.date < todayStart && $0.steps > 0 }
        func night(endingOn day: Date) -> SleepNight? {
            nights[calendar.startOfDay(for: day)].flatMap { $0.hasSleep ? $0 : nil }
        }
        func metGoal(_ night: SleepNight) -> Bool {
            SleepStreak.meets(night, goalHours: sleepGoalHours)
        }

        var insights: [SleepActivityInsight] = []

        // Sleep the night after a day, by whether the day met the step goal.
        if stepGoal > 0 {
            var goal: [Double] = []
            var other: [Double] = []
            for day in pastDays {
                guard let next = calendar.date(byAdding: .day, value: 1, to: day.date),
                      let night = night(endingOn: next) else { continue }
                if day.steps >= stepGoal { goal.append(night.asleep / 60) } else { other.append(night.asleep / 60) }
            }
            if let insight = compare(.sleepAfterStepGoal, goal, other, minCount: minDays, isWorthShowing: {
                abs($0) >= minSleepMinutes
            }) {
                insights.append(insight)
            }
        }

        // Steps the day after a night, by whether the night met the sleep goal.
        do {
            var goal: [Double] = []
            var other: [Double] = []
            for day in pastDays {
                guard let night = night(endingOn: day.date) else { continue }
                if metGoal(night) { goal.append(Double(day.steps)) } else { other.append(Double(day.steps)) }
            }
            if let insight = compare(.stepsAfterSleepGoal, goal, other, minCount: minDays, isWorthShowing: { _ in true }),
               abs(insight.relative) >= minStepsShare {
                insights.append(insight)
            }
        }

        // Run and jog speed, by whether the night before met the sleep goal.
        do {
            var goal: [Double] = []
            var other: [Double] = []
            for session in sessions where session.kind != .walk && session.duration > 0 && session.distanceMeters > 1 {
                guard let night = night(endingOn: session.start) else { continue }
                let speed = session.distanceMeters / session.duration * 3.6
                if metGoal(night) { goal.append(speed) } else { other.append(speed) }
            }
            if let insight = compare(.speedAfterSleepGoal, goal, other, minCount: minSessions, isWorthShowing: { _ in true }),
               abs(insight.relative) >= minSpeedShare {
                insights.append(insight)
            }
        }

        return insights.sorted { abs($0.relative) > abs($1.relative) }
    }

    private static func compare(
        _ kind: SleepActivityInsight.Kind,
        _ goal: [Double],
        _ other: [Double],
        minCount: Int,
        isWorthShowing: (Double) -> Bool
    ) -> SleepActivityInsight? {
        guard goal.count >= minCount, other.count >= minCount else { return nil }
        let goalAverage = goal.reduce(0, +) / Double(goal.count)
        let otherAverage = other.reduce(0, +) / Double(other.count)
        guard otherAverage > 0 else { return nil }
        let difference = goalAverage - otherAverage
        guard isWorthShowing(difference) else { return nil }
        return SleepActivityInsight(
            kind: kind,
            difference: difference,
            relative: difference / otherAverage,
            goalCount: goal.count,
            otherCount: other.count
        )
    }
}
