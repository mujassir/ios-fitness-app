import AppIntents
import WidgetKit

/// Goal window the widget should show.
enum RunCheckWidgetPeriod: String, AppEnum {
    case daily
    case weekly
    case monthly

    nonisolated static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Period")
    }

    nonisolated static var caseDisplayRepresentations: [RunCheckWidgetPeriod: DisplayRepresentation] {
        [
            .daily: "Daily",
            .weekly: "Weekly",
            .monthly: "Monthly"
        ]
    }

    var title: String {
        switch self {
        case .daily: String(localized: "Today")
        case .weekly: String(localized: "This Week")
        case .monthly: String(localized: "This Month")
        }
    }
}

struct RunCheckWidgetIntent: WidgetConfigurationIntent {
    /// Keep the intent title empty so Edit Widget doesn’t show a second
    /// “RunCheck” under the system header (app name already appears there).
    nonisolated static var title: LocalizedStringResource { "" }
    /// Required by AppIntent; empty text still drew a blank row before when
    /// paired with Widget `.description("")`. Avoid setting a widget
    /// description, and keep this empty.
    nonisolated static var description: IntentDescription {
        IntentDescription("")
    }

    @Parameter(title: "Period", default: .daily)
    var period: RunCheckWidgetPeriod?

    // Inline toggles (no secondary popup). Defaults match app-enabled tabs.
    @Parameter(title: "Running")
    var showRunning: Bool?

    @Parameter(title: "Jogging")
    var showJogging: Bool?

    @Parameter(title: "Walk")
    var showWalk: Bool?

    @Parameter(title: "Steps")
    var showSteps: Bool?

    @Parameter(title: "Energy")
    var showEnergy: Bool?

    @Parameter(title: "Sleep")
    var showSleep: Bool?

    /// Days in a row at the daily step goal, shown beside the period.
    @Parameter(title: "Step Streak")
    var showStreak: Bool?

    init() {
        let enabled = Set(WidgetSnapshot.appEnabledTabRaws())
        period = .daily
        showRunning = enabled.contains("run")
        showJogging = enabled.contains("jog")
        showWalk = enabled.contains("walk")
        showSteps = enabled.contains("stepper")
        showEnergy = enabled.contains("energy")
        showSleep = enabled.contains("sleep")
        showStreak = false
        // At least Steps if nothing is on in the app yet.
        if !(showRunning == true || showJogging == true || showWalk == true
                || showSteps == true || showEnergy == true || showSleep == true) {
            showSteps = true
        }
    }

    init(
        period: RunCheckWidgetPeriod?,
        showRunning: Bool?,
        showJogging: Bool?,
        showWalk: Bool?,
        showSteps: Bool?,
        showEnergy: Bool?,
        showSleep: Bool? = false,
        showStreak: Bool? = false
    ) {
        self.period = period
        self.showRunning = showRunning
        self.showJogging = showJogging
        self.showWalk = showWalk
        self.showSteps = showSteps
        self.showEnergy = showEnergy
        self.showSleep = showSleep
        self.showStreak = showStreak
    }

    static var parameterSummary: some ParameterSummary {
        // Plain list — a Summary("…") sentence left odd header spacing.
        Summary {
            \.$period
            \.$showRunning
            \.$showJogging
            \.$showWalk
            \.$showSteps
            \.$showEnergy
            \.$showSleep
            \.$showStreak
        }
    }

    var resolvedPeriod: RunCheckWidgetPeriod {
        period ?? .daily
    }

    var selectedTabRaws: [String] {
        let flags: [(String, Bool?)] = [
            ("run", showRunning),
            ("jog", showJogging),
            ("walk", showWalk),
            ("stepper", showSteps),
            ("energy", showEnergy),
            ("sleep", showSleep)
        ]
        let explicit = flags.compactMap { raw, flag -> String? in
            flag == true ? raw : nil
        }
        if !explicit.isEmpty {
            let order = WidgetSnapshot.appTabOrderRaws()
            return order.filter(Set(explicit).contains)
        }
        // Nothing ticked yet — fall back to app-enabled modes.
        let enabled = Set(WidgetSnapshot.appEnabledTabRaws())
        let ordered = WidgetSnapshot.appTabOrderRaws().filter(enabled.contains)
        return ordered.isEmpty ? ["stepper"] : ordered
    }
}
