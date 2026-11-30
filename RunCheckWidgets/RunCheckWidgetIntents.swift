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
        case .daily: "Today"
        case .weekly: "This week"
        case .monthly: "This month"
        }
    }
}

struct RunCheckWidgetIntent: WidgetConfigurationIntent {
    nonisolated static var title: LocalizedStringResource { "RunCheck" }
    /// Empty so Edit Widget doesn't show a subtitle under the title.
    nonisolated static var description: IntentDescription {
        IntentDescription("")
    }

    @Parameter(title: "Period", default: .daily)
    var period: RunCheckWidgetPeriod?

    // Inline toggles under Modes (no secondary popup). Defaults match app-enabled tabs.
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

    init() {
        let enabled = Set(WidgetSnapshot.appEnabledTabRaws())
        period = .daily
        showRunning = enabled.contains("run")
        showJogging = enabled.contains("jog")
        showWalk = enabled.contains("walk")
        showSteps = enabled.contains("stepper")
        showEnergy = enabled.contains("energy")
        // At least Steps if nothing is on in the app yet.
        if !(showRunning == true || showJogging == true || showWalk == true
                || showSteps == true || showEnergy == true) {
            showSteps = true
        }
    }

    init(
        period: RunCheckWidgetPeriod?,
        showRunning: Bool?,
        showJogging: Bool?,
        showWalk: Bool?,
        showSteps: Bool?,
        showEnergy: Bool?
    ) {
        self.period = period
        self.showRunning = showRunning
        self.showJogging = showJogging
        self.showWalk = showWalk
        self.showSteps = showSteps
        self.showEnergy = showEnergy
    }

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$period)") {
            \.$showRunning
            \.$showJogging
            \.$showWalk
            \.$showSteps
            \.$showEnergy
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
            ("energy", showEnergy)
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
