import Foundation

/// Goal suggestions worked out from the person's own history.
enum GoalSuggestions {
    /// Days looked at when deciding whether to suggest a higher goal.
    static let raiseWindow = 14
    /// Days in that window the goal must have been met.
    static let raiseDaysNeeded = 10
    /// Days of history behind a new running or jogging goal.
    static let historyDays = 30

    /// Starting distance (km) for a new running or jogging goal, from each
    /// day's distance of that kind over the last 30 days. Daily is a typical
    /// active day; weekly and monthly are the average week and month.
    /// nil when there was no activity of that kind.
    static func startingDistanceKm(dailyMeters: [Double], period: GoalPeriod) -> Double? {
        let active = dailyMeters.filter { $0 >= 100 }
        guard !active.isEmpty else { return nil }
        let totalKm = dailyMeters.reduce(0, +) / 1000
        let km: Double
        switch period {
        case .daily: km = totalKm / Double(active.count)
        case .weekly: km = totalKm / Double(dailyMeters.count) * 7
        case .monthly: km = totalKm / Double(dailyMeters.count) * 30
        }
        return snap(km, increment: period.distanceIncrementKm, range: period.distanceRangeKm)
    }

    static func snap(_ value: Double, increment: Double, range: ClosedRange<Double>) -> Double {
        let snapped = (value / increment).rounded() * increment
        return min(max(snapped, range.lowerBound), range.upperBound)
    }

    /// True when the goal was met on at least 10 of the last 14 days.
    static func shouldRaise(dailyProgress: [Double]) -> Bool {
        dailyProgress.suffix(raiseWindow).filter { $0 >= 1 }.count >= raiseDaysNeeded
    }

    /// About 10% higher, on the goal's step and at least one step up.
    /// nil when the goal is already at the top of its range.
    static func raised(_ goal: Double, increment: Double, upperBound: Double) -> Double? {
        let target = ((goal * 1.1) / increment).rounded() * increment
        let nextStep = ((goal / increment).rounded(.down) + 1) * increment
        let next = min(max(target, nextStep), upperBound)
        return next > goal ? next : nil
    }
}

extension AppSettings {
    /// The daily goal behind a tab's ring, in its own unit (km, kcal or
    /// steps). nil for running or jogging without a goal.
    func dailyGoal(for tab: ActivityTab) -> Double? {
        switch tab.focus {
        case .kind(let kind): distanceGoalKm(for: kind, .daily)
        case .energy: Double(energyGoal(.daily))
        case .sleep: sleepGoalHours
        case .race: nil
        case .steps, .summary: Double(dailyStepGoal)
        }
    }

    func setDailyGoal(_ value: Double, for tab: ActivityTab) {
        switch tab.focus {
        case .kind(let kind): setDistanceGoalKm(value, for: kind, .daily)
        case .energy: setEnergyGoal(Int(value), for: .daily)
        case .sleep: sleepGoalHours = value
        case .race: break
        case .steps, .summary: setStepGoal(Int(value), for: .daily)
        }
    }

    func dailyGoalIncrement(for tab: ActivityTab) -> Double {
        switch tab.focus {
        case .kind: GoalPeriod.daily.distanceIncrementKm
        case .energy: Double(GoalPeriod.daily.energyIncrement)
        case .sleep: GoalDefaults.sleepHoursIncrement
        case .steps, .summary, .race: Double(GoalPeriod.daily.stepIncrement)
        }
    }

    func dailyGoalUpperBound(for tab: ActivityTab) -> Double {
        switch tab.focus {
        case .kind: GoalPeriod.daily.distanceRangeKm.upperBound
        case .energy: Double(GoalPeriod.daily.energyRange.upperBound)
        case .sleep: GoalDefaults.sleepHoursRange.upperBound
        case .steps, .summary, .race: Double(GoalPeriod.daily.stepRange.upperBound)
        }
    }

    func formattedDailyGoal(_ value: Double, for tab: ActivityTab) -> String {
        switch tab.focus {
        case .kind: Formatters.distance(value * 1000, metric: usesMetric)
        case .energy: String(localized: "\(Formatters.steps(Int(value))) kcal")
        case .sleep: Formatters.sleepDuration(value * 3600)
        case .steps, .summary, .race: String(localized: "\(Int(value)) steps")
        }
    }
}
