import AppIntents
import WidgetKit

/// Which mode a Home Screen / Lock Screen widget should highlight.
enum RunCheckWidgetFocus: String, AppEnum {
    case all
    case run
    case jog
    case walk
    case stepper
    case energy

    nonisolated static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Mode")
    }

    nonisolated static var caseDisplayRepresentations: [RunCheckWidgetFocus: DisplayRepresentation] {
        [
            .all: "All enabled",
            .run: "Running",
            .jog: "Jogging",
            .walk: "Walk",
            .stepper: "Steps",
            .energy: "Energy"
        ]
    }

    var tabRaw: String? {
        switch self {
        case .all: nil
        case .run, .jog, .walk, .stepper, .energy: rawValue
        }
    }
}

struct RunCheckWidgetIntent: WidgetConfigurationIntent {
    nonisolated static var title: LocalizedStringResource { "RunCheck" }
    nonisolated static var description: IntentDescription {
        IntentDescription("Daily progress for the tabs you enabled.")
    }

    @Parameter(title: "Show", default: .all)
    var focus: RunCheckWidgetFocus
}
