import Foundation

/// A week-by-week plan up to race day. What's saved is where the runner
/// started; every week's target is worked out from that and the race date, so
/// it works for any race and doesn't move when a week goes well or badly.
struct TrainingPlan: Codable, Equatable, Sendable {
    enum Stage: String, CaseIterable, Identifiable, Sendable {
        case base, build, peak, taper, raceWeek

        var id: String { rawValue }

        init(weeksToRace: Int) {
            self = switch weeksToRace {
            case ...0: .raceWeek
            case 1...2: .taper
            case 3: .peak
            case 4...7: .build
            default: .base
            }
        }

        var title: String {
            switch self {
            case .base: String(localized: "Base", comment: "Training stage: easy running to start")
            case .build: String(localized: "Build", comment: "Training stage: distance goes up")
            case .peak: String(localized: "Peak", comment: "Training stage: the longest week")
            case .taper: String(localized: "Taper", comment: "Training stage: running less before the race")
            case .raceWeek: String(localized: "Race week")
            }
        }

        var detail: String {
            switch self {
            case .base: String(localized: "Easy running, so your legs get used to it.")
            case .build: String(localized: "Your distance goes up a little each week.")
            case .peak: String(localized: "Your biggest week and longest run.")
            case .taper: String(localized: "Run less, so you start the race fresh.")
            case .raceWeek: String(localized: "Short, easy runs and plenty of rest.")
            }
        }
    }

    struct Week: Identifiable, Equatable, Sendable {
        /// The week's first day (Sunday, as in Stats).
        let start: Date
        let weeksToRace: Int
        let targetMeters: Double
        /// Zero in race week: the race is the long run.
        let longRunMeters: Double

        var id: Date { start }
        var stage: Stage { Stage(weeksToRace: weeksToRace) }
    }

    /// Weekly distance and long run when the plan was turned on.
    var baseWeeklyMeters: Double
    var baseLongRunMeters: Double
    var startDate: Date
    /// Weekdays to run on, 1 (Sunday) to 7 (Saturday), long run included.
    var runDays: [Int]
    var longRunDay: Int

    /// Where someone with little or no recent running starts.
    static let minBaseWeeklyMeters = 6_000.0
    static let minBaseLongRunMeters = 3_000.0
    /// Distance goes up by this much a week.
    static let weeklyGrowth = 1.1
    /// Every fourth week is an easier one.
    static let easierWeek = 4
    static let easierShare = 0.8

    /// Starts from the last 4 full weeks of runs and jogs.
    static func starting(
        from weeks: [TrainingWeek],
        runDays: [Int],
        longRunDay: Int,
        now: Date = .now,
        calendar: Calendar = StatsPeriod.sundayCalendar
    ) -> TrainingPlan {
        let thisWeek = StatsPeriod.startOfWeek(containing: now, calendar: calendar)
        let full = weeks.filter { $0.start < thisWeek }.suffix(4)
        let average = full.isEmpty ? 0 : full.reduce(0) { $0 + $1.trainingMeters } / Double(full.count)
        let longest = full.map(\.longestTrainingMeters).max() ?? 0
        return TrainingPlan(
            baseWeeklyMeters: max(average, minBaseWeeklyMeters),
            baseLongRunMeters: max(longest, minBaseLongRunMeters),
            startDate: now,
            runDays: runDays,
            longRunDay: longRunDay
        )
    }

    /// The most a week and a long run build up to for a race distance.
    static func caps(raceMeters: Double) -> (weekly: Double, longRun: Double) {
        switch raceMeters {
        case ..<7_000: (20_000, 8_000)
        case ..<14_000: (30_000, 14_000)
        case ..<30_000: (45_000, 19_000)
        default: (60_000, 32_000)
        }
    }

    /// The long run worth reaching before racing a distance.
    static func neededLongRun(raceMeters: Double) -> Double {
        switch raceMeters {
        case ..<7_000: 3_000
        case ..<14_000: 6_000
        case ..<30_000: 14_000
        default: 26_000
        }
    }

    /// Weeks left before race week, from a week's first day. A race on a
    /// Sunday or Monday counts the week before it as race week.
    static func weeksToRace(from weekStart: Date, raceDate: Date, calendar: Calendar) -> Int {
        let days = calendar.dateComponents([.day], from: weekStart, to: calendar.startOfDay(for: raceDate)).day ?? 0
        let raceWeekday = days % 7
        let weeks = days / 7
        return max(0, raceWeekday <= 1 ? weeks - 1 : weeks)
    }

    /// Every week from the plan's start to race week.
    func weeks(
        raceDate: Date,
        raceMeters: Double,
        calendar: Calendar = StatsPeriod.sundayCalendar
    ) -> [Week] {
        let first = StatsPeriod.startOfWeek(containing: startDate, calendar: calendar)
        let caps = Self.caps(raceMeters: raceMeters)
        // Someone already running more than the cap keeps their distance.
        let weeklyCap = max(caps.weekly, baseWeeklyMeters)
        let longCap = max(caps.longRun, baseLongRunMeters)
        var weekly = baseWeeklyMeters
        var long = baseLongRunMeters
        var result: [Week] = []
        var start = first
        while start <= raceDate {
            let left = Self.weeksToRace(from: start, raceDate: raceDate, calendar: calendar)
            let index = result.count
            var share = 1.0
            var longShare = 1.0
            switch Stage(weeksToRace: left) {
            case .base, .build, .peak:
                if left > 3, index % Self.easierWeek == Self.easierWeek - 1 {
                    share = Self.easierShare
                    longShare = Self.easierShare
                } else if index > 0 {
                    weekly = min(weekly * Self.weeklyGrowth, weeklyCap)
                    long = min(long * Self.weeklyGrowth, longCap)
                }
            case .taper:
                share = left == 2 ? 0.75 : 0.55
                longShare = left == 2 ? 0.65 : 0.45
            case .raceWeek:
                share = 0.3
                longShare = 0
            }
            result.append(Week(
                start: start,
                weeksToRace: left,
                targetMeters: Self.rounded(max(weekly * share, long * longShare)),
                longRunMeters: Self.rounded(long * longShare)
            ))
            // Race day can open a new week of its own; race week is one row.
            if left == 0 { break }
            guard let next = calendar.date(byAdding: .day, value: 7, to: start) else { break }
            start = next
        }
        return result
    }

    /// To the nearest half kilometre: a target, not a measurement.
    private static func rounded(_ meters: Double) -> Double {
        (meters / 500).rounded() * 500
    }

    /// The longest of `distances` the plan gets ready for, or the shortest
    /// when there isn't time for any of them.
    func suggestedDistance(
        from distances: [RaceGoal.Distance],
        raceDate: Date,
        calendar: Calendar = StatsPeriod.sundayCalendar
    ) -> RaceGoal.Distance? {
        let sorted = distances.filter { $0.meters != nil }.sorted { ($0.meters ?? 0) < ($1.meters ?? 0) }
        return sorted.last { isEnoughTime(raceDate: raceDate, raceMeters: $0.meters ?? 0, calendar: calendar) } ?? sorted.first
    }

    /// Whether the long run gets far enough before race day.
    func isEnoughTime(
        raceDate: Date,
        raceMeters: Double,
        calendar: Calendar = StatsPeriod.sundayCalendar
    ) -> Bool {
        let longest = weeks(raceDate: raceDate, raceMeters: raceMeters, calendar: calendar)
            .map(\.longRunMeters).max() ?? 0
        return max(longest, baseLongRunMeters) >= Self.neededLongRun(raceMeters: raceMeters)
    }

    /// The first day of the weekend here (Friday in Saudi Arabia).
    static func defaultLongRunDay(now: Date = .now, calendar: Calendar = .current) -> Int {
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: now) }
        let weekend = Set(days.filter(calendar.isDateInWeekend).map { calendar.component(.weekday, from: $0) })
        // The weekend day whose day before isn't one.
        return weekend.first { !weekend.contains(($0 + 5) % 7 + 1) } ?? 7
    }

    /// Three days a week, spread out around the long run.
    static func defaultRunDays(longRunDay: Int) -> [Int] {
        [longRunDay, (longRunDay + 1) % 7 + 1, (longRunDay + 3) % 7 + 1].sorted()
    }
}
