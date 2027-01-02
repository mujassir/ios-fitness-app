import SwiftUI

/// The optional bottom tabs. Summary and Settings are always shown.
enum ActivityTab: String, CaseIterable, Identifiable {
    case run
    case jog
    case walk
    case stepper
    case energy
    case sleep
    case race

    var id: String { rawValue }

    /// False for Sleep and Race, which have no ring on Summary.
    var isActivity: Bool { self != .sleep && self != .race }

    var title: String {
        switch self {
        case .run: String(localized: "Running")
        case .jog: String(localized: "Jogging")
        case .walk: String(localized: "Walk")
        case .stepper: String(localized: "Steps")
        case .energy: String(localized: "Energy")
        case .sleep: String(localized: "Sleep")
        case .race: String(localized: "Race")
        }
    }

    var symbol: String {
        switch self {
        case .run: ActivityKind.run.symbol
        case .jog: ActivityKind.jog.symbol
        case .walk: ActivityKind.walk.symbol
        case .stepper: "shoeprints.fill"
        case .energy: "flame.fill"
        case .sleep: "bed.double.fill"
        case .race: "flag.checkered"
        }
    }

    var focus: StatsFocus {
        switch self {
        case .run: .kind(.run)
        case .jog: .kind(.jog)
        case .walk: .kind(.walk)
        case .stepper: .steps
        case .energy: .energy
        case .sleep: .sleep
        case .race: .race
        }
    }

    /// One colour per mode, used for its tab icon, switch, goal, rings and
    /// selected day or week.
    var color: Color {
        switch self {
        case .run: ActivityKind.run.color
        case .jog: ActivityKind.jog.color
        case .walk: ActivityKind.walk.color
        case .stepper: Palette.steps
        case .energy: Palette.energy
        case .sleep: Palette.sleep
        case .race: Palette.race
        }
    }

    /// New installs default to Steps. Existing users who never saved tabs keep Running via migration in `AppSettings`.
    static let defaultEnabled: Set<ActivityTab> = [.stepper]
    /// Pre–1.2 default used when onboarding was completed before tabs were persisted.
    static let legacyDefaultEnabled: Set<ActivityTab> = [.run]
}

/// What a stats screen shows: everything, one activity kind, or steps.
enum StatsFocus: Hashable {
    var color: Color {
        switch self {
        case .summary: .accentColor
        case .kind(let kind): kind.color
        case .steps: Palette.steps
        case .energy: Palette.energy
        case .sleep: Palette.sleep
        case .race: Palette.race
        }
    }

    /// Text on top of `color`, for the selected day, week or month.
    var onColor: Color {
        self == .summary ? Palette.onAccent : .white
    }

    case summary
    case kind(ActivityKind)
    case steps
    case energy
    case sleep
    /// Has its own screen (`RaceTabView`), not a stats one.
    case race

    var title: String {
        switch self {
        case .summary: String(localized: "Summary")
        case .kind(.run): ActivityTab.run.title
        case .kind(.jog): ActivityTab.jog.title
        case .kind(.walk): ActivityTab.walk.title
        case .steps: ActivityTab.stepper.title
        case .energy: ActivityTab.energy.title
        case .sleep: ActivityTab.sleep.title
        case .race: ActivityTab.race.title
        }
    }
}

/// The period a goal covers. Week and Month views use their own goals.
enum GoalPeriod: String, CaseIterable, Identifiable {
    case daily
    case weekly
    case monthly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily: String(localized: "Daily")
        case .weekly: String(localized: "Week")
        case .monthly: String(localized: "Month")
        }
    }

    init(_ period: StatsPeriod) {
        switch period {
        case .daily: self = .daily
        case .week: self = .weekly
        case .month: self = .monthly
        }
    }

    var stepRange: ClosedRange<Int> {
        switch self {
        case .daily: 1_000...40_000
        case .weekly: 5_000...280_000
        case .monthly: 20_000...1_200_000
        }
    }

    var stepIncrement: Int {
        switch self {
        case .daily: 500
        case .weekly: 2_500
        case .monthly: 10_000
        }
    }

    var distanceRangeKm: ClosedRange<Double> {
        switch self {
        case .daily: 0.5...50
        case .weekly: 1...300
        case .monthly: 5...1_000
        }
    }

    var distanceIncrementKm: Double {
        switch self {
        case .daily: 0.5
        case .weekly: 1
        case .monthly: 5
        }
    }

    /// Weekly goals default to five times the daily goal, monthly to twenty.
    var dailyMultiplier: Int {
        switch self {
        case .daily: 1
        case .weekly: 5
        case .monthly: 20
        }
    }

    var energyRange: ClosedRange<Int> {
        switch self {
        case .daily: 50...3_000
        case .weekly: 250...20_000
        case .monthly: 1_000...80_000
        }
    }

    var energyIncrement: Int {
        switch self {
        case .daily: 25
        case .weekly: 250
        case .monthly: 1_000
        }
    }

    /// Calendar anchor used for one-shot goal celebration keys.
    static func celebrationAnchor(_ period: GoalPeriod, now: Date = .now) -> Date {
        switch period {
        case .daily:
            Calendar.current.startOfDay(for: now)
        case .weekly:
            StatsPeriod.startOfWeek(containing: now)
        case .monthly:
            Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: now)) ?? now
        }
    }
}

/// Starting goals for a new install. Steps start at 4,000 a day; the walk
/// and energy goals are what those steps come to. Running and jogging have
/// no goal until the person sets one.
enum GoalDefaults {
    static let dailySteps = 4_000
    static let sleepHours = 8.0
    static let sleepHoursRange: ClosedRange<Double> = 4...12
    static let sleepHoursIncrement = 0.25

    /// Walking pace used to turn the default steps into time, for energy.
    static let walkingSpeedKmh = 5.0

    /// 4,000 steps at the standard walking stride (0.76 m), about 3 km.
    static var dailyWalkKm: Double { dailyWalkKm(strideMeters: ActivityKind.defaultWalkStrideMeters) }

    /// 4,000 steps at `strideMeters` (the step length from Apple Health when
    /// there is one), to the nearest 0.1 km.
    static func dailyWalkKm(strideMeters: Double) -> Double {
        let km = Double(dailySteps) * strideMeters / 1000
        return (km * 10).rounded() / 10
    }

    /// Active energy for walking the default steps, rounded to 10 kcal.
    /// About 160 kcal at 70 kg.
    static func dailyEnergyKcal(weightKilograms: Double) -> Int {
        let hours = dailyWalkKm / walkingSpeedKmh
        let kcal = CalorieEstimator.kilocalories(
            kind: .walk,
            duration: hours * 3600,
            weightKilograms: weightKilograms
        )
        return max(10, Int((kcal / 10).rounded()) * 10)
    }

    /// Where the stepper starts when someone first sets a running or
    /// jogging goal for a period.
    static func suggestedDistanceKm(_ period: GoalPeriod) -> Double {
        dailyWalkKm * Double(period.dailyMultiplier)
    }
}
