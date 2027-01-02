import Foundation

/// The kinds of personal best RunCheck keeps (issue #35).
enum PersonalBestKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case fastestKm
    case fastestMile
    case fastest5K
    case fastest10K
    case fastestHalfMarathon
    case fastestMarathon
    case longestRun
    case longestJog
    case longestWalk
    case mostStepsDay
    case mostStepsWeek
    case mostDistanceDay

    var id: String { rawValue }

    /// Fastest times are better when lower; everything else when higher.
    var lowerIsBetter: Bool {
        switch self {
        case .fastestKm, .fastestMile, .fastest5K, .fastest10K, .fastestHalfMarathon, .fastestMarathon: true
        default: false
        }
    }

    /// The distance a fastest-time record covers.
    var distanceMeters: Double? {
        switch self {
        case .fastestKm: 1000
        case .fastestMile: PersonalBests.mile
        case .fastest5K: 5000
        case .fastest10K: 10_000
        case .fastestHalfMarathon: PersonalBests.halfMarathon
        case .fastestMarathon: PersonalBests.marathon
        default: nil
        }
    }

    /// True for records set by one session (and shown on it).
    var isSessionRecord: Bool {
        switch self {
        case .mostStepsDay, .mostStepsWeek, .mostDistanceDay: false
        default: true
        }
    }

    var title: String {
        switch self {
        case .fastestKm: String(localized: "Fastest km")
        case .fastestMile: String(localized: "Fastest mile")
        case .fastest5K: String(localized: "Fastest 5 km")
        case .fastest10K: String(localized: "Fastest 10 km")
        case .fastestHalfMarathon: String(localized: "Fastest half marathon")
        case .fastestMarathon: String(localized: "Fastest marathon")
        case .longestRun: String(localized: "Longest run")
        case .longestJog: String(localized: "Longest jog")
        case .longestWalk: String(localized: "Longest walk")
        case .mostStepsDay: String(localized: "Most steps in a day")
        case .mostStepsWeek: String(localized: "Most steps in a week")
        case .mostDistanceDay: String(localized: "Most distance in a day")
        }
    }

    var symbol: String {
        switch self {
        case .fastestKm, .fastestMile, .fastest5K, .fastest10K, .fastestHalfMarathon, .fastestMarathon: "stopwatch.fill"
        case .longestRun: ActivityKind.run.symbol
        case .longestJog: ActivityKind.jog.symbol
        case .longestWalk: ActivityKind.walk.symbol
        case .mostStepsDay, .mostStepsWeek: "shoeprints.fill"
        case .mostDistanceDay: "point.bottomleft.forward.to.point.topright.scurvepath"
        }
    }

    /// Which records to list: the fastest mile for miles, the fastest km
    /// otherwise.
    static func shown(metric: Bool) -> [PersonalBestKind] {
        allCases.filter { $0 != (metric ? .fastestMile : .fastestKm) }
    }
}

/// One personal best.
struct PersonalBest: Codable, Equatable, Sendable, Identifiable {
    var kind: PersonalBestKind
    /// Seconds for the fastest times, metres for distances, steps for steps.
    var value: Double
    /// The session's start, or the start of the day or week.
    var date: Date
    /// The kind of session that set it, for session records.
    var activity: ActivityKind?

    var id: PersonalBestKind { kind }

    func isBetter(than other: PersonalBest) -> Bool {
        kind.lowerIsBetter ? value < other.value : value > other.value
    }

    /// True when `session` is the one that set this record.
    func wasSet(by session: HealthActivitySession) -> Bool {
        kind.isSessionRecord
            && activity == session.kind
            && abs(date.timeIntervalSince(session.start)) < 60
    }
}

/// Personal bests from sessions and daily totals (issue #35).
struct PersonalBests: Codable, Equatable, Sendable {
    var records: [PersonalBest] = []

    static let mile = 1609.344
    static let halfMarathon = 21_097.5
    static let marathon = 42_195.0
    /// Faster than this (about 25 km/h over the distance) is a Health glitch,
    /// not a personal best.
    static let maxPlausibleSpeed = 25 / 3.6

    subscript(kind: PersonalBestKind) -> PersonalBest? {
        records.first { $0.kind == kind }
    }

    var isEmpty: Bool { records.isEmpty }

    /// The records `session` set.
    func records(setBy session: HealthActivitySession) -> [PersonalBest] {
        records.filter { $0.wasSet(by: session) }
    }

    /// Works out the bests from `sessions` (runs and jogs for the fastest
    /// times), and from daily steps and distance.
    static func compute(
        sessions: [HealthActivitySession],
        days: [HealthDaySummary],
        calendar: Calendar = StatsPeriod.sundayCalendar
    ) -> PersonalBests {
        var best: [PersonalBestKind: PersonalBest] = [:]
        func offer(_ record: PersonalBest) {
            if let current = best[record.kind], !record.isBetter(than: current) { return }
            best[record.kind] = record
        }

        for session in sessions {
            switch session.kind {
            case .run: offer(.init(kind: .longestRun, value: session.distanceMeters, date: session.start, activity: .run))
            case .jog: offer(.init(kind: .longestJog, value: session.distanceMeters, date: session.start, activity: .jog))
            case .walk: offer(.init(kind: .longestWalk, value: session.distanceMeters, date: session.start, activity: .walk))
            }
            guard session.kind != .walk else { continue }
            for kind in PersonalBestKind.allCases where kind.distanceMeters != nil {
                guard let meters = kind.distanceMeters,
                      let time = fastestTime(over: meters, in: session) else { continue }
                offer(.init(kind: kind, value: time, date: session.start, activity: session.kind))
            }
        }

        var weeks: [Date: Int] = [:]
        for day in days {
            let start = calendar.startOfDay(for: day.date)
            if day.steps > 0 {
                offer(.init(kind: .mostStepsDay, value: Double(day.steps), date: start))
                weeks[StatsPeriod.startOfWeek(containing: start, calendar: calendar), default: 0] += day.steps
            }
            if day.distanceMeters > 1 {
                offer(.init(kind: .mostDistanceDay, value: day.distanceMeters, date: start))
            }
        }
        for (start, steps) in weeks {
            offer(.init(kind: .mostStepsWeek, value: Double(steps), date: start))
        }

        let ordered = PersonalBestKind.allCases.compactMap { best[$0] }
        return PersonalBests(records: ordered)
    }

    /// The shortest time to cover `meters` in one stretch of `session`, from
    /// its splits: one split for 1 km or a mile, five 1 km splits in a row for
    /// 5 km, and for a half marathon 21 splits plus the share of the next one
    /// that makes up the last 97.5 m. Nil when the session is shorter or the
    /// time is too fast to be real.
    static func fastestTime(over meters: Double, in session: HealthActivitySession) -> TimeInterval? {
        guard session.distanceMeters >= meters * 0.999 else { return nil }
        let unit = meters == mile ? mile : 1000
        var count = Int((meters / unit).rounded(.down))
        var extra = meters - Double(count) * unit
        // 5 km is five whole splits; floating point can leave a hair either way.
        if extra < 1 {
            extra = 0
        } else if unit - extra < 1 {
            count += 1
            extra = 0
        }
        let splits = session.splits(unitMeters: unit)
        let whole = splits.filter { !$0.isPartial }
        guard count > 0 || extra > 0, whole.count >= count else { return nil }
        // The session may be up to 0.1% short; the last bit is then timed at
        // the pace of the split it falls in.
        let shortfall = meters * 0.001 + 1
        var fastest: TimeInterval?
        for start in 0...(whole.count - count) {
            var time = splits[start..<(start + count)].reduce(0) { $0 + $1.duration }
            if extra > 0 {
                guard start + count < splits.count else { continue }
                let next = splits[start + count]
                guard next.distanceMeters > 0, next.distanceMeters >= extra - shortfall else { continue }
                time += next.duration * extra / next.distanceMeters
            }
            guard time > 0, meters / time <= maxPlausibleSpeed else { continue }
            fastest = min(fastest ?? time, time)
        }
        return fastest
    }

    /// These bests updated with `fresh`, worked out from data starting at
    /// `scannedFrom`. A record set before then is kept when it's still the
    /// best (that data wasn't looked at again); one set after is replaced,
    /// since the fresh scan saw the same data (with possibly new settings).
    func merged(with fresh: PersonalBests, scannedFrom: Date) -> PersonalBests {
        let merged = PersonalBestKind.allCases.compactMap { kind -> PersonalBest? in
            let kept = self[kind].flatMap { $0.date < scannedFrom ? $0 : nil }
            switch (kept, fresh[kind]) {
            case let (kept?, new?): return new.isBetter(than: kept) ? new : kept
            case let (kept?, nil): return kept
            case let (nil, new): return new
            }
        }
        return PersonalBests(records: merged)
    }
}
