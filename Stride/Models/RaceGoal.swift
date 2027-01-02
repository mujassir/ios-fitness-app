import Foundation

/// The race someone is training for: one at a time, set in Settings → Goals.
struct RaceGoal: Codable, Equatable, Sendable {
    enum Distance: String, Codable, CaseIterable, Identifiable, Sendable {
        case fiveK
        case tenK
        case half
        case marathon
        case custom

        var id: String { rawValue }

        /// Nil for a custom distance, which the race keeps itself.
        var meters: Double? {
            switch self {
            case .fiveK: 5000
            case .tenK: 10_000
            case .half: PersonalBests.halfMarathon
            case .marathon: PersonalBests.marathon
            case .custom: nil
            }
        }

        /// For the middle of a sentence ("From your best 10 km on 2 Dec").
        var inSentence: String {
            switch self {
            case .fiveK: String(localized: "5 km")
            case .tenK: String(localized: "10 km")
            case .half: String(localized: "half marathon", comment: "Distance in a sentence")
            case .marathon: String(localized: "marathon", comment: "Distance in a sentence")
            case .custom: String(localized: "race", comment: "Distance in a sentence")
            }
        }

        var title: String {
            switch self {
            case .fiveK: String(localized: "5 km")
            case .tenK: String(localized: "10 km")
            case .half: String(localized: "Half marathon")
            case .marathon: String(localized: "Marathon")
            case .custom: String(localized: "Custom")
            }
        }
    }

    /// Where the race is in time, for the countdown card.
    enum Phase: Equatable, Sendable {
        /// Days to go, 1 or more.
        case upcoming(days: Int)
        case raceDay
        /// Days since the race, 1 to `RaceGoal.daysShownAfter`.
        case finished(daysAgo: Int)
        /// More than `daysShownAfter` days after the race: no card.
        case expired
    }

    /// The card stays this many days after the race, then hides.
    static let daysShownAfter = 7

    var name: String = ""
    /// The race day (any time on it).
    var date: Date
    var distance: Distance
    /// The distance in metres when `distance` is `.custom`.
    var customMeters: Double?
    /// The finish time aimed for, in seconds; nil when there's none.
    var goalSeconds: TimeInterval?
    /// When the race was added: the training block's weekly chart starts here.
    var createdAt: Date = .now
    // Everything below is optional so races saved by earlier versions still load.
    /// The organised event this race came from (`RaceEvent.id`), if any.
    var eventID: String?
    /// The user's own note that they've signed up with the organiser.
    var isRegistered: Bool?
    /// The training plan, when one is on.
    var plan: TrainingPlan?
    /// The reminders asked for; nil when they're off.
    var reminders: RaceReminderSettings?
    /// Preparation guide items ticked off (`RaceGuide.Item.id`).
    var checkedGuideItems: [String]?

    var event: RaceEvent? { eventID.flatMap(RaceEvent.event(id:)) }

    /// A date to do with this race: Gregorian for an organised event, in the
    /// iPhone's calendar for the user's own.
    func text(_ date: Date, _ style: Date.FormatStyle) -> String {
        event == nil ? date.formatted(style) : RaceEvent.text(date, style)
    }

    /// The race's own picture: the event's, or one that suits any city.
    var icon: String { event?.icon ?? RaceEvent.defaultIcon }

    var meters: Double {
        distance.meters ?? customMeters ?? 0
    }

    /// The name given, or the distance ("Marathon", "15 km").
    func title(metric: Bool) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if let event { return String(localized: event.name) }
        if distance == .custom { return Formatters.distance(meters, metric: metric) }
        return distance.title
    }

    /// Local calendar days from today to race day: 0 on the day, negative after.
    func daysToGo(now: Date = .now, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        let raceDay = calendar.startOfDay(for: date)
        return calendar.dateComponents([.day], from: today, to: raceDay).day ?? 0
    }

    func phase(now: Date = .now, calendar: Calendar = .current) -> Phase {
        let days = daysToGo(now: now, calendar: calendar)
        if days > 0 { return .upcoming(days: days) }
        if days == 0 { return .raceDay }
        if -days <= Self.daysShownAfter { return .finished(daysAgo: -days) }
        return .expired
    }

    /// The goal time spread evenly over the distance, or nil with no goal time.
    var goalSecondsPerMeter: Double? {
        guard let goalSeconds, goalSeconds > 0, meters > 0 else { return nil }
        return goalSeconds / meters
    }
}
