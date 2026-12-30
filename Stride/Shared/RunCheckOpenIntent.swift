import AppIntents

// Shared by the app and the widget extension, so Control Center and Action
// button controls (issue #44) can run the same Open Tab intent that Siri and
// Shortcuts use (issue #15). The intent opens the app and runs there.

/// Today, this week or this month.
enum RunCheckIntentPeriod: String, AppEnum {
    case today
    case week
    case month

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Period")
    }

    static var caseDisplayRepresentations: [RunCheckIntentPeriod: DisplayRepresentation] {
        [
            .today: DisplayRepresentation(title: "Today", synonyms: ["Daily"]),
            .week: DisplayRepresentation(title: "This Week", synonyms: ["Week", "Weekly"]),
            .month: DisplayRepresentation(title: "This Month", synonyms: ["Month", "Monthly"])
        ]
    }

    /// The period as the widget deep link spells it (`GoalPeriod.rawValue`).
    var widgetRaw: String {
        switch self {
        case .today: "daily"
        case .week: "weekly"
        case .month: "monthly"
        }
    }

    /// For a title, e.g. on a control.
    var title: String {
        switch self {
        case .today: String(localized: "Today")
        case .week: String(localized: "This Week")
        case .month: String(localized: "This Month")
        }
    }
}

/// A screen of the app to open.
enum RunCheckIntentTab: String, AppEnum {
    case summary
    case steps
    case walk
    case jog
    case run
    case energy
    case sleep
    case race

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Tab")
    }

    static var caseDisplayRepresentations: [RunCheckIntentTab: DisplayRepresentation] {
        [
            .summary: "Summary",
            .steps: "Steps",
            .walk: DisplayRepresentation(title: "Walk", synonyms: ["Walking"]),
            .jog: DisplayRepresentation(title: "Jogging", synonyms: ["Jog"]),
            .run: DisplayRepresentation(title: "Running", synonyms: ["Run"]),
            .energy: "Energy",
            .sleep: "Sleep",
            .race: "Race"
        ]
    }

    /// `summary` or an `ActivityTab.rawValue`, as the deep link takes it.
    var deepLinkRaw: String {
        switch self {
        case .summary: "summary"
        case .steps: "stepper"
        case .walk: "walk"
        case .jog: "jog"
        case .run: "run"
        case .energy: "energy"
        case .sleep: "sleep"
        case .race: "race"
        }
    }

    /// The tab's name, as the tab bar shows it.
    var title: String {
        switch self {
        case .summary: String(localized: "Summary")
        case .steps: String(localized: "Steps")
        case .walk: String(localized: "Walk")
        case .jog: String(localized: "Jogging")
        case .run: String(localized: "Running")
        case .energy: String(localized: "Energy")
        case .sleep: String(localized: "Sleep")
        case .race: String(localized: "Race")
        }
    }

    /// The tab bar's symbol.
    var symbol: String {
        switch self {
        case .summary: "chart.bar.fill"
        case .steps: "shoeprints.fill"
        case .walk: "figure.walk"
        case .jog: "figure.walk.motion"
        case .run: "figure.run"
        case .energy: "flame.fill"
        case .sleep: "bed.double.fill"
        case .race: "flag.checkered"
        }
    }
}

struct OpenRunCheckTabIntent: AppIntent {
    static var title: LocalizedStringResource { "Open Tab" }
    static var description: IntentDescription {
        IntentDescription("Opens RunCheck on a tab, showing today, this week or this month.")
    }
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Tab", default: .summary)
    var tab: RunCheckIntentTab

    @Parameter(title: "Period", default: .today)
    var period: RunCheckIntentPeriod

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$tab) for \(\.$period)")
    }

    init() {}

    init(tab: RunCheckIntentTab, period: RunCheckIntentPeriod) {
        self.tab = tab
        self.period = period
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        // The same link the widgets use; a tab that's turned off opens Summary.
        // A control runs this in the app, since the intent opens it.
        AppModel.shared.handleOpenURL(
            RunCheckURL.widgetURL(tabRaw: tab.deepLinkRaw, periodRaw: period.widgetRaw)
        )
        #endif
        return .result()
    }
}
