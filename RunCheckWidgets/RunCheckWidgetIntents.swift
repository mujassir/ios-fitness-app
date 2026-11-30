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

/// One activity mode the person can tick in Edit Widget.
enum RunCheckWidgetMode: String, AppEnum, CaseIterable {
    case run
    case jog
    case walk
    case stepper
    case energy

    nonisolated static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Mode")
    }

    nonisolated static var caseDisplayRepresentations: [RunCheckWidgetMode: DisplayRepresentation] {
        [
            .run: "Running",
            .jog: "Jogging",
            .walk: "Walk",
            .stepper: "Steps",
            .energy: "Energy"
        ]
    }
}

struct RunCheckWidgetIntent: WidgetConfigurationIntent {
    nonisolated static var title: LocalizedStringResource { "RunCheck" }
    nonisolated static var description: IntentDescription {
        IntentDescription("Progress for the modes you pick, by day, week, or month.")
    }

    @Parameter(title: "Period", default: .daily)
    var period: RunCheckWidgetPeriod?

    /// Checkbox list in Edit Widget. Defaults match modes enabled in the app.
    @Parameter(title: "Modes")
    var modes: [RunCheckWidgetMode]?

    init() {
        period = .daily
        modes = Self.defaultModesFromApp()
    }

    init(period: RunCheckWidgetPeriod?, modes: [RunCheckWidgetMode]?) {
        self.period = period
        self.modes = modes
    }

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$period) · \(\.$modes)")
    }

    /// Modes turned on in RunCheck (App Group), in the person's tab order.
    static func defaultModesFromApp() -> [RunCheckWidgetMode] {
        let enabled = Set(WidgetSnapshot.appEnabledTabRaws())
        let ordered = WidgetSnapshot.appTabOrderRaws().compactMap(RunCheckWidgetMode.init(rawValue:))
        let picked = ordered.filter { enabled.contains($0.rawValue) }
        return picked.isEmpty ? [.stepper] : picked
    }

    var resolvedPeriod: RunCheckWidgetPeriod {
        period ?? .daily
    }

    var selectedTabRaws: [String] {
        let enabledDefaults = Set(WidgetSnapshot.appEnabledTabRaws())
        let ordered = WidgetSnapshot.appTabOrderRaws()
        let selected = Set((modes ?? []).map(\.rawValue))
        // Prefer the person's ticks; if none yet, use app-enabled defaults.
        let effective = selected.isEmpty ? enabledDefaults : selected
        return ordered.filter(effective.contains)
    }
}
