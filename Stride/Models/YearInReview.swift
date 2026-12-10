import Foundation

/// Which calendar a Year in Review follows. Everyone gets the Gregorian
/// year; a phone set to a Hijri calendar also gets the Hijri year.
enum YearCalendar: String, CaseIterable, Identifiable, Hashable, Sendable {
    case gregorian
    case hijri

    var id: String { rawValue }

    static let hijriIdentifiers: Set<Calendar.Identifier> = [
        .islamic, .islamicCivil, .islamicTabular, .islamicUmmAlQura
    ]

    /// True when the phone's calendar is a Hijri one.
    static func phoneUsesHijri(_ phone: Calendar = .current) -> Bool {
        hijriIdentifiers.contains(phone.identifier)
    }

    /// The calendars offered: Gregorian, plus Hijri on a Hijri phone.
    static func available(_ phone: Calendar = .current) -> [YearCalendar] {
        phoneUsesHijri(phone) ? [.gregorian, .hijri] : [.gregorian]
    }

    /// The calendar itself, with the phone's time zone, language and first
    /// weekday. Hijri uses the phone's own Hijri calendar (Umm al-Qura when
    /// the phone isn't set to one).
    func calendar(_ phone: Calendar = .current) -> Calendar {
        var calendar: Calendar
        switch self {
        case .gregorian:
            calendar = Calendar(identifier: .gregorian)
        case .hijri:
            calendar = Calendar(identifier: Self.phoneUsesHijri(phone) ? phone.identifier : .islamicUmmAlQura)
        }
        calendar.timeZone = phone.timeZone
        calendar.locale = phone.locale
        calendar.firstWeekday = phone.firstWeekday
        return calendar
    }

    var title: String {
        switch self {
        case .gregorian: String(localized: "Gregorian")
        case .hijri: String(localized: "Hijri")
        }
    }

    /// "2026", or "1448 AH" for a Hijri year.
    func yearName(_ year: Int) -> String {
        let number = year.formatted(.number.grouping(.never))
        switch self {
        case .gregorian: return number
        case .hijri: return String(localized: "\(number) AH")
        }
    }
}

/// A year of movement and sleep, for the Year in Review (issue #34).
struct YearInReview: Equatable, Sendable {
    /// One year in one calendar.
    struct Key: Hashable, Sendable {
        var calendar: YearCalendar
        var year: Int

        /// The review a screen opens on: a Hijri year while it's ending or
        /// just ended (and the Gregorian one isn't), otherwise the Gregorian one.
        static func `default`(on date: Date = .now, phone: Calendar = .current) -> Key {
            if YearCalendar.phoneUsesHijri(phone) {
                let hijri = YearCalendar.hijri.calendar(phone)
                let gregorian = YearCalendar.gregorian.calendar(phone)
                if YearInReview.isSeason(date, calendar: hijri), !YearInReview.isSeason(date, calendar: gregorian) {
                    return Key(calendar: .hijri, year: YearInReview.defaultYear(on: date, calendar: hijri))
                }
            }
            return Key(calendar: .gregorian, year: YearInReview.defaultYear(on: date, calendar: YearCalendar.gregorian.calendar(phone)))
        }

        /// The reviews Summary offers on `date`: each calendar in its last or first month.
        static func inSeason(on date: Date = .now, phone: Calendar = .current) -> [Key] {
            YearCalendar.available(phone).compactMap { kind in
                let calendar = kind.calendar(phone)
                guard YearInReview.isSeason(date, calendar: calendar) else { return nil }
                return Key(calendar: kind, year: YearInReview.defaultYear(on: date, calendar: calendar))
            }
        }

        var name: String { calendar.yearName(year) }
    }

    struct KindTotal: Equatable, Sendable {
        var sessions: Int
        var distanceMeters: Double
        var duration: TimeInterval
    }

    struct MonthSteps: Equatable, Sendable {
        var month: Date
        var steps: Int
    }

    struct WeekdaySteps: Equatable, Sendable {
        /// 1 = Sunday.
        var weekday: Int
        var averageSteps: Int
    }

    struct Session: Equatable, Sendable {
        var kind: ActivityKind
        var date: Date
        var distanceMeters: Double
        var duration: TimeInterval
    }

    let year: Int
    let yearCalendar: YearCalendar
    /// The first and last day the review covers (the last is today while the
    /// year is still going).
    let firstDay: Date
    let lastDay: Date
    /// The day after `lastDay`.
    let end: Date
    let steps: Int
    let distanceMeters: Double
    let calories: Double
    /// Days with any steps.
    let activeDays: Int
    let daysAtStepGoal: Int
    let bestStepStreak: Int
    let byKind: [ActivityKind: KindTotal]
    /// The longest run, or the longest jog when there were no runs.
    let longestSession: Session?
    /// The month with the most steps, and its steps.
    let bestMonth: MonthSteps?
    /// The weekday with the most steps on average.
    let busiestWeekday: WeekdaySteps?
    /// Average sleep a night (naps left out), over nights with sleep.
    let averageSleep: TimeInterval?
    let nightsAtSleepGoal: Int
    let nightsWithSleep: Int

    var key: Key { Key(calendar: yearCalendar, year: year) }

    func contains(_ date: Date) -> Bool { date >= firstDay && date < end }

    var isEmpty: Bool { steps == 0 && distanceMeters < 1 && byKind.values.allSatisfy { $0.sessions == 0 } }

    /// The year the review offers on `date`: last year through January, so
    /// the whole year is there, and this year from February.
    static func defaultYear(on date: Date = .now, calendar: Calendar = .current) -> Int {
        let components = calendar.dateComponents([.year, .month], from: date)
        let year = components.year ?? 2026
        return components.month == 1 ? year - 1 : year
    }

    /// True in the year's last and first month (December and January, or
    /// Dhu al-Hijjah and Muharram), when Summary offers the review.
    static func isSeason(_ date: Date = .now, calendar: Calendar = .current) -> Bool {
        let month = calendar.component(.month, from: date)
        return month == 12 || month == 1
    }

    /// The first day of `year` and the day after its last day (or after
    /// today, while it's still going).
    static func range(of year: Int, today: Date = .now, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? today
        let nextYear = calendar.date(byAdding: .year, value: 1, to: start) ?? start
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: today)) ?? today
        return (start, min(nextYear, tomorrow))
    }

    /// - Parameters:
    ///   - days: daily totals; days outside `year` are ignored.
    ///   - sessions: listed sessions; those outside `year` are ignored.
    ///   - kindStats: every session's totals per kind, short ones included.
    ///   - nights: nights of sleep keyed by the day they end.
    static func compute(
        year: Int,
        days: [HealthDaySummary],
        sessions: [HealthActivitySession],
        kindStats: [ActivityKind: ActivityKindStats],
        nights: [Date: SleepNight],
        stepGoal: Int,
        sleepGoalHours: Double,
        today: Date = .now,
        yearCalendar: YearCalendar = .gregorian,
        calendar: Calendar = .current
    ) -> YearInReview {
        let range = range(of: year, today: today, calendar: calendar)
        let inYear: (Date) -> Bool = { $0 >= range.start && $0 < range.end }
        let yearDays = days.filter { inYear(calendar.startOfDay(for: $0.date)) }
        let yearSessions = sessions.filter { inYear($0.start) }
        let lastDay = calendar.date(byAdding: .day, value: -1, to: range.end) ?? range.start

        var byKind: [ActivityKind: KindTotal] = [:]
        for kind in ActivityKind.allCases {
            let listed = yearSessions.filter { $0.kind == kind }
            let stats = kindStats[kind] ?? ActivityKindStats()
            byKind[kind] = KindTotal(
                sessions: listed.count,
                distanceMeters: max(stats.distanceMeters, listed.reduce(0) { $0 + $1.distanceMeters }),
                duration: max(stats.duration, listed.reduce(0) { $0 + $1.duration })
            )
        }

        let longestSession = (yearSessions.filter { $0.kind == .run }.max { $0.distanceMeters < $1.distanceMeters }
            ?? yearSessions.filter { $0.kind == .jog }.max { $0.distanceMeters < $1.distanceMeters })
            .map { Session(kind: $0.kind, date: $0.start, distanceMeters: $0.distanceMeters, duration: $0.duration) }

        var months: [Date: Int] = [:]
        var weekdaySteps: [Int: (total: Int, days: Int)] = [:]
        for day in yearDays {
            let start = calendar.startOfDay(for: day.date)
            if let month = calendar.dateInterval(of: .month, for: start)?.start {
                months[month, default: 0] += day.steps
            }
            let weekday = calendar.component(.weekday, from: start)
            let current = weekdaySteps[weekday] ?? (0, 0)
            weekdaySteps[weekday] = (current.total + day.steps, current.days + 1)
        }
        var bestMonth: MonthSteps?
        for (month, steps) in months.sorted(by: { $0.key < $1.key }) where steps > (bestMonth?.steps ?? 0) {
            bestMonth = MonthSteps(month: month, steps: steps)
        }
        var busiestWeekday: WeekdaySteps?
        for (weekday, sum) in weekdaySteps.sorted(by: { $0.key < $1.key }) where sum.days > 0 && sum.total > 0 {
            let average = sum.total / sum.days
            if average > (busiestWeekday?.averageSteps ?? 0) {
                busiestWeekday = WeekdaySteps(weekday: weekday, averageSteps: average)
            }
        }

        let streak = StepStreak.compute(
            stepsByDay: Dictionary(yearDays.map { ($0.date, $0.steps) }, uniquingKeysWith: +),
            goal: stepGoal,
            today: lastDay,
            calendar: calendar
        )

        let yearNights = nights.values.filter { inYear($0.date) && $0.hasSleep }

        return YearInReview(
            year: year,
            yearCalendar: yearCalendar,
            firstDay: range.start,
            lastDay: lastDay,
            end: range.end,
            steps: yearDays.reduce(0) { $0 + $1.steps },
            distanceMeters: yearDays.reduce(0) { $0 + $1.distanceMeters },
            calories: yearDays.reduce(0) { $0 + $1.calories },
            activeDays: yearDays.filter { $0.steps > 0 }.count,
            daysAtStepGoal: stepGoal > 0 ? yearDays.filter { $0.steps >= stepGoal }.count : 0,
            bestStepStreak: streak.best,
            byKind: byKind,
            longestSession: longestSession,
            bestMonth: bestMonth,
            busiestWeekday: busiestWeekday,
            averageSleep: yearNights.isEmpty
                ? nil
                : yearNights.reduce(0) { $0 + $1.asleep } / Double(yearNights.count),
            nightsAtSleepGoal: yearNights.filter { SleepStreak.meets($0, goalHours: sleepGoalHours) }.count,
            nightsWithSleep: yearNights.count
        )
    }
}
