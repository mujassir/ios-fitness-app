import AppIntents
import SwiftUI
import WidgetKit

// Control Center, Lock Screen and Action button controls (issue #44). Both
// run the shared Open Tab intent, which opens RunCheck on a tab and period.

/// Today's steps, from the snapshot the app writes for the widgets. Tapping
/// it opens Steps for today.
struct StepsTodayControl: ControlWidget {
    static let kind = "com.mujassir.runcheck.control.steps"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: Provider()) { steps in
            ControlWidgetButton(action: OpenRunCheckTabIntent(tab: .steps, period: .today)) {
                Label {
                    Text("Steps")
                    Text(verbatim: steps)
                } icon: {
                    Image(systemName: RunCheckIntentTab.steps.symbol)
                }
            }
        }
        .displayName("Steps Today")
        .description("Shows today's steps. Tap to open Steps in RunCheck.")
    }

    struct Provider: ControlValueProvider {
        var previewValue: String { 6240.formatted() }

        func currentValue() async throws -> String {
            Self.stepsToday(in: WidgetSnapshotStore.load())
        }

        /// Today's step count, or a dash when RunCheck hasn't written one
        /// today (so yesterday's steps never show as today's).
        static func stepsToday(in snapshot: WidgetSnapshot?, now: Date = .now) -> String {
            guard let snapshot,
                  Calendar.current.isDate(snapshot.updatedAt, inSameDayAs: now),
                  let steps = snapshot.modes.first(where: { $0.tabRaw == "stepper" })
            else { return "–" }
            return steps.daily.shortValue
        }
    }
}

/// Opens RunCheck on a chosen tab and period.
struct OpenRunCheckControl: ControlWidget {
    static let kind = "com.mujassir.runcheck.control.open"

    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(kind: Self.kind, provider: Provider()) { value in
            ControlWidgetButton(action: OpenRunCheckTabIntent(tab: value.tab, period: value.period)) {
                Label {
                    Text(value.tab.title)
                    Text(value.period.title)
                } icon: {
                    Image(systemName: value.tab.symbol)
                }
            }
        }
        .displayName("Open RunCheck")
        .description("Opens RunCheck on a tab, showing today, this week or this month.")
        .promptsForUserConfiguration()
    }

    struct Value: Sendable {
        var tab: RunCheckIntentTab
        var period: RunCheckIntentPeriod
    }

    struct Provider: AppIntentControlValueProvider {
        func previewValue(configuration: OpenRunCheckControlConfiguration) -> Value {
            Value(tab: configuration.tab, period: configuration.period)
        }

        func currentValue(configuration: OpenRunCheckControlConfiguration) async throws -> Value {
            Value(tab: configuration.tab, period: configuration.period)
        }
    }
}

struct OpenRunCheckControlConfiguration: ControlConfigurationIntent {
    static var title: LocalizedStringResource { "Open RunCheck" }

    @Parameter(title: "Tab", default: .summary)
    var tab: RunCheckIntentTab

    @Parameter(title: "Period", default: .today)
    var period: RunCheckIntentPeriod
}
