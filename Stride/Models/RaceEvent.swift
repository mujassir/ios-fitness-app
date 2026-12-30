import Foundation

/// An organised race people can set up in a tap. The race goal, plan, guide
/// and reminders work without one: a new city is one more entry in `all`.
struct RaceEvent: Identifiable, Equatable, Sendable {
    struct Option: Identifiable, Equatable, Sendable {
        let distance: RaceGoal.Distance
        /// The organiser's minimum age; nil when none is given.
        let minimumAge: Int?
        /// The organiser's own training guide.
        let guideURL: URL?

        var id: RaceGoal.Distance { distance }
    }

    /// The picture for races with no event of their own.
    static let defaultIcon = "RaceDefault"

    /// Saved with the race, so never change one that has shipped.
    let id: String
    let name: LocalizedStringResource
    let city: LocalizedStringResource
    /// The banner shows on iPhones set to this region.
    let regionCode: String
    /// Race day, in the Gregorian calendar.
    let year: Int
    let month: Int
    let day: Int
    let options: [Option]
    /// Nil hides the Register button.
    let registrationURL: URL?
    let infoURL: URL
    let arabicInfoURL: URL?
    /// An image in Assets.xcassets. Our own artwork, never the event's logo.
    let icon: String

    static let all: [RaceEvent] = [
        // From sportsforall.com.sa/riyadh-marathon-2027, checked 23 December 2026.
        RaceEvent(
            id: "riyadh-2027",
            name: "Riyadh Marathon",
            city: "Riyadh",
            regionCode: "SA",
            year: 2027, month: 2, day: 6,
            options: [
                Option(distance: .marathon, minimumAge: 20, guideURL: guide("42KM_GUIDEBOOK_EN")),
                Option(distance: .half, minimumAge: 18, guideURL: guide("21KM_GUIDEBOOK_EN")),
                Option(distance: .tenK, minimumAge: 17, guideURL: guide("10K_GUIDEBOOK_En-_-101125")),
                Option(distance: .fiveK, minimumAge: nil, guideURL: guide("5KM_GUIDEBOOK_En-_-101125")),
            ],
            registrationURL: URL(string: "https://in.sportsforall-register.com/riyadh-marathon-20271794584940663"),
            infoURL: URL(string: "https://sportsforall.com.sa/riyadh-marathon-2027/")!,
            arabicInfoURL: URL(string: "https://sportsforall.com.sa/ar/riyadh-marathon-2027/"),
            icon: "RaceRiyadh"
        ),
    ]

    private static func guide(_ name: String) -> URL? {
        URL(string: "https://sportsforall.com.sa/wp-content/uploads/2025/11/\(name).pdf")
    }

    static func event(id: String) -> RaceEvent? {
        all.first { $0.id == id }
    }

    /// Events still to come, soonest first.
    static func upcoming(in events: [RaceEvent] = all, now: Date = .now) -> [RaceEvent] {
        events.filter { $0.daysToGo(now: now) > 0 }.sorted { $0.date() < $1.date() }
    }

    /// The event to offer on Summary: the next one in the iPhone's region
    /// whose banner hasn't been closed.
    static func forBanner(
        in events: [RaceEvent] = all,
        region: String? = Locale.current.region?.identifier,
        dismissed: [String],
        now: Date = .now
    ) -> RaceEvent? {
        upcoming(in: events, now: now).first { $0.regionCode == region && !dismissed.contains($0.id) }
    }

    /// Midday on race day, so it's that date whatever the iPhone's calendar.
    func date(timeZone: TimeZone = .current) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
    }

    func daysToGo(now: Date = .now, calendar: Calendar = .current) -> Int {
        RaceGoal(date: date(timeZone: calendar.timeZone), distance: .marathon).daysToGo(now: now, calendar: calendar)
    }

    /// Organised races are known by their Gregorian date, so theirs is shown
    /// that way on an iPhone set to the Hijri calendar too.
    static func text(_ date: Date, _ style: Date.FormatStyle) -> String {
        var style = style
        style.calendar = Calendar(identifier: .gregorian)
        return date.formatted(style)
    }

    func option(for distance: RaceGoal.Distance) -> Option? {
        options.first { $0.distance == distance }
    }

    var localizedInfoURL: URL {
        Locale.current.language.languageCode == .arabic ? (arabicInfoURL ?? infoURL) : infoURL
    }
}
