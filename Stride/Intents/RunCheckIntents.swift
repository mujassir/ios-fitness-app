import AppIntents
import SwiftUI

// Siri and Shortcuts (issue #15). The intents run in the app process, so
// they read Health with the app's own model and reuse its Week and Month
// results. Values come from the same rings the Summary tab and the widgets
// show, so Siri never says a different number from the app.

// MARK: - Parameters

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

    var goalPeriod: GoalPeriod {
        switch self {
        case .today: .daily
        case .week: .weekly
        case .month: .monthly
        }
    }

    /// The period as the widget deep link spells it.
    var widgetRaw: String { goalPeriod.rawValue }

    /// Lower case, for the middle of a sentence ("Walking this week: …").
    var inSentence: String {
        switch self {
        case .today: String(localized: "today", comment: "Siri: period in a sentence")
        case .week: String(localized: "this week", comment: "Siri: period in a sentence")
        case .month: String(localized: "this month", comment: "Siri: period in a sentence")
        }
    }
}

/// Walking, jogging or running, for distance questions.
enum RunCheckIntentActivity: String, AppEnum {
    case walk
    case jog
    case run

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Activity")
    }

    static var caseDisplayRepresentations: [RunCheckIntentActivity: DisplayRepresentation] {
        [
            .walk: DisplayRepresentation(title: "Walking", synonyms: ["Walk", "Walked"]),
            .jog: DisplayRepresentation(title: "Jogging", synonyms: ["Jog", "Jogged"]),
            .run: DisplayRepresentation(title: "Running", synonyms: ["Run", "Ran"])
        ]
    }

    var tab: ActivityTab {
        switch self {
        case .walk: .walk
        case .jog: .jog
        case .run: .run
        }
    }

    var kind: ActivityKind {
        switch self {
        case .walk: .walk
        case .jog: .jog
        case .run: .run
        }
    }
}

/// A goal with a ring: steps, a distance or energy.
enum RunCheckIntentGoal: String, AppEnum {
    case steps
    case walk
    case jog
    case run
    case energy

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Goal")
    }

    static var caseDisplayRepresentations: [RunCheckIntentGoal: DisplayRepresentation] {
        [
            .steps: DisplayRepresentation(title: "Steps", synonyms: ["Step"]),
            .walk: DisplayRepresentation(title: "Walking", synonyms: ["Walk"]),
            .jog: DisplayRepresentation(title: "Jogging", synonyms: ["Jog"]),
            .run: DisplayRepresentation(title: "Running", synonyms: ["Run"]),
            .energy: DisplayRepresentation(title: "Energy", synonyms: ["Calories"])
        ]
    }

    var tab: ActivityTab {
        switch self {
        case .steps: .stepper
        case .walk: .walk
        case .jog: .jog
        case .run: .run
        case .energy: .energy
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
            .sleep: "Sleep"
        ]
    }

    /// `summary` or an `ActivityTab.rawValue`, as the deep link takes it.
    var deepLinkRaw: String {
        switch self {
        case .summary: "summary"
        case .steps: ActivityTab.stepper.rawValue
        case .walk: ActivityTab.walk.rawValue
        case .jog: ActivityTab.jog.rawValue
        case .run: ActivityTab.run.rawValue
        case .energy: ActivityTab.energy.rawValue
        case .sleep: ActivityTab.sleep.rawValue
        }
    }
}

// MARK: - Answers

/// What Siri says and shows for one ring.
struct RunCheckIntentAnswer {
    let tab: ActivityTab
    let title: String
    let symbol: String
    let color: Color
    /// The amount alone, e.g. "6,240" or "3.2 km".
    let value: String
    /// Against the goal, e.g. "6,240 of 10,000", or the amount with no goal.
    let detail: String
    /// Share of the goal (1 = met), or nil when there's no goal.
    let progress: Double?

    var percent: Int? { progress.map(Self.percent) }

    static func percent(_ progress: Double) -> Int {
        Int((max(progress, 0) * 100).rounded())
    }

    init(ring: SummaryRings.Ring, hasGoal: Bool) {
        tab = ring.id
        title = ring.title
        symbol = ring.symbol
        color = ring.color
        value = ring.value
        detail = ring.detail
        progress = hasGoal ? ring.progress : nil
    }

    /// "Walking this week: 12.4 of 15 km, 83% of your goal." or, with no
    /// goal, "Running today: 3.2 km. No goal set."
    func sentence(period: RunCheckIntentPeriod) -> String {
        if let percent {
            return String(
                localized: "\(title) \(period.inSentence): \(detail), \(percent)% of your goal.",
                comment: "Siri answer: mode, period, amount of goal, percent"
            )
        }
        return String(
            localized: "\(title) \(period.inSentence): \(detail). No goal set.",
            comment: "Siri answer when the mode has no goal for the period"
        )
    }
}

@MainActor
enum RunCheckIntentStats {
    static func range(for period: RunCheckIntentPeriod) -> HealthKitService.DateRange {
        switch period {
        case .today: HealthKitService.dayRange(.now)
        case .week: HealthKitService.weekRange(StatsPeriod.startOfWeek(containing: .now))
        case .month: HealthKitService.monthRange()
        }
    }

    static func breakdown(_ period: RunCheckIntentPeriod, model: AppModel) -> ActivityStatsBreakdown {
        let detection = model.settings.detection
        let weight = model.settings.weightKilograms
        switch period {
        case .today:
            return model.health.stats(on: .now, detection: detection, weightKilograms: weight)
        case .week:
            let range = range(for: .week)
            return model.health.rangeStats(
                from: range.start,
                to: range.end,
                detection: detection,
                weightKilograms: weight
            )
        case .month:
            return model.health.monthStats(detection: detection, weightKilograms: weight)
        }
    }

    static func answer(for tab: ActivityTab, period: RunCheckIntentPeriod, model: AppModel) -> RunCheckIntentAnswer {
        let ring = SummaryRings.ring(
            for: tab,
            settings: model.settings,
            breakdown: breakdown(period, model: model),
            goalPeriod: period.goalPeriod
        )
        let hasGoal: Bool = switch tab.focus {
        case .kind(let kind): model.settings.distanceGoalKm(for: kind, period.goalPeriod) != nil
        default: true
        }
        return RunCheckIntentAnswer(ring: ring, hasGoal: hasGoal)
    }

    static func meters(for kind: ActivityKind, period: RunCheckIntentPeriod, model: AppModel) -> Double {
        (breakdown(period, model: model).byKind[kind] ?? ActivityKindStats()).distanceMeters
    }
}

enum RunCheckIntentError: Error, CustomLocalizedStringResourceConvertible {
    case healthUnavailable

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .healthUnavailable: "Apple Health is not available on this device."
        }
    }
}

/// Intents that read Health. They load the app's data, and when Health
/// access is missing they ask to open RunCheck instead of answering zero.
protocol RunCheckHealthIntent: ForegroundContinuableIntent {}

extension RunCheckHealthIntent {
    @MainActor
    func loadedModel(for periods: [RunCheckIntentPeriod]) async throws -> AppModel {
        let model = AppModel.shared
        let health = model.health
        guard health.isAvailable else { throw RunCheckIntentError.healthUnavailable }
        guard model.settings.hasCompletedOnboarding else {
            throw needsToContinueInForegroundError(
                "Open RunCheck to set it up and allow Apple Health."
            ) { model.pendingOpenTabRaw = "summary" }
        }
        await health.updateAuthorizationStatus()
        guard health.isAuthorized else {
            throw needsToContinueInForegroundError(
                "RunCheck needs access to Apple Health. Open RunCheck to allow it."
            ) { model.pendingOpenTabRaw = "summary" }
        }
        await model.loadForIntent(periods.filter { $0 != .today }.map(RunCheckIntentStats.range(for:)))
        if health.accessLikelyMissing {
            throw needsToContinueInForegroundError(
                "RunCheck can't read any steps or workouts from Apple Health. Open RunCheck to turn on access."
            ) { model.pendingOpenTabRaw = "summary" }
        }
        return model
    }
}

// MARK: - Snippet

struct RunCheckIntentSnippet: View {
    let answer: RunCheckIntentAnswer
    let periodTitle: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(answer.color.opacity(0.2), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: min(answer.progress ?? 0, 1))
                    .stroke(answer.color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: answer.symbol)
                    .font(.headline)
                    .foregroundStyle(answer.color)
            }
            .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(answer.title) · \(periodTitle)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(answer.value)
                    .font(.title2.weight(.bold).monospacedDigit())
                if let percent = answer.percent {
                    Text("\(answer.detail) · \(percent)%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("No goal set")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding()
    }
}

// MARK: - Value intents

struct StepsTodayIntent: RunCheckHealthIntent {
    static var title: LocalizedStringResource { "Steps Today" }
    static var description: IntentDescription {
        IntentDescription("Returns how many steps you've taken today, from Apple Health.")
    }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog & ShowsSnippetView {
        let model = try await loadedModel(for: [.today])
        let answer = RunCheckIntentStats.answer(for: .stepper, period: .today, model: model)
        let steps = RunCheckIntentStats.breakdown(.today, model: model).totals.steps
        let percent = answer.percent ?? 0
        return .result(
            value: steps,
            dialog: "You've taken \(answer.value) steps today, \(percent)% of your goal.",
            view: RunCheckIntentSnippet(answer: answer, periodTitle: RunCheckIntentPeriod.today.inSentence)
        )
    }
}

struct EnergyTodayIntent: RunCheckHealthIntent {
    static var title: LocalizedStringResource { "Energy Today" }
    static var description: IntentDescription {
        IntentDescription("Returns the active energy you've burned today, in kilocalories.")
    }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Measurement<UnitEnergy>> & ProvidesDialog & ShowsSnippetView {
        let model = try await loadedModel(for: [.today])
        let answer = RunCheckIntentStats.answer(for: .energy, period: .today, model: model)
        let kcal = RunCheckIntentStats.breakdown(.today, model: model).totals.calories
        let percent = answer.percent ?? 0
        return .result(
            value: Measurement(value: kcal.rounded(), unit: UnitEnergy.kilocalories),
            dialog: "You've burned \(answer.value) today, \(percent)% of your goal.",
            view: RunCheckIntentSnippet(answer: answer, periodTitle: RunCheckIntentPeriod.today.inSentence)
        )
    }
}

struct DistanceIntent: RunCheckHealthIntent {
    static var title: LocalizedStringResource { "Distance" }
    static var description: IntentDescription {
        IntentDescription("Returns how far you walked, jogged or ran today, this week or this month.")
    }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }

    @Parameter(title: "Activity", default: .walk)
    var activity: RunCheckIntentActivity

    @Parameter(title: "Period", default: .today)
    var period: RunCheckIntentPeriod

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$activity) distance \(\.$period)")
    }

    init() {}

    init(activity: RunCheckIntentActivity, period: RunCheckIntentPeriod) {
        self.activity = activity
        self.period = period
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Measurement<UnitLength>> & ProvidesDialog & ShowsSnippetView {
        let model = try await loadedModel(for: [period])
        let answer = RunCheckIntentStats.answer(for: activity.tab, period: period, model: model)
        let meters = RunCheckIntentStats.meters(for: activity.kind, period: period, model: model)
        let unit: UnitLength = model.settings.usesMetric ? .kilometers : .miles
        let distance = Measurement(value: meters, unit: UnitLength.meters).converted(to: unit)
        return .result(
            value: distance,
            dialog: "\(answer.sentence(period: period))",
            view: RunCheckIntentSnippet(answer: answer, periodTitle: period.inSentence)
        )
    }
}

struct GoalProgressIntent: RunCheckHealthIntent {
    static var title: LocalizedStringResource { "Goal Progress" }
    static var description: IntentDescription {
        IntentDescription("Returns how far along you are with a daily, weekly or monthly goal, as a percentage.")
    }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }

    @Parameter(title: "Goal", default: .steps)
    var goal: RunCheckIntentGoal

    @Parameter(title: "Period", default: .today)
    var period: RunCheckIntentPeriod

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$goal) goal progress \(\.$period)")
    }

    init() {}

    init(goal: RunCheckIntentGoal, period: RunCheckIntentPeriod) {
        self.goal = goal
        self.period = period
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog & ShowsSnippetView {
        let model = try await loadedModel(for: [period])
        let answer = RunCheckIntentStats.answer(for: goal.tab, period: period, model: model)
        return .result(
            value: answer.percent ?? 0,
            dialog: "\(answer.sentence(period: period))",
            view: RunCheckIntentSnippet(answer: answer, periodTitle: period.inSentence)
        )
    }
}

// MARK: - Open intent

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
        // The same link the widgets use; a tab that's turned off opens Summary.
        AppModel.shared.handleOpenURL(
            RunCheckURL.widgetURL(tabRaw: tab.deepLinkRaw, periodRaw: period.widgetRaw)
        )
        return .result()
    }
}

// MARK: - Siri and Spotlight

struct RunCheckShortcuts: AppShortcutsProvider {
    static var shortcutTileColor: ShortcutTileColor { .lime }

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StepsTodayIntent(),
            phrases: [
                "How many steps have I taken in \(.applicationName)",
                "My steps in \(.applicationName)",
                "\(.applicationName) steps today",
                "Steps today in \(.applicationName)"
            ],
            shortTitle: "Steps Today",
            systemImageName: "shoeprints.fill"
        )
        AppShortcut(
            intent: DistanceIntent(),
            phrases: [
                "\(.applicationName) \(\.$activity) distance",
                "How far have I been \(\.$activity) in \(.applicationName)"
            ],
            shortTitle: "Distance",
            systemImageName: "figure.walk"
        )
        AppShortcut(
            intent: GoalProgressIntent(),
            phrases: [
                "\(.applicationName) goal progress",
                "How close am I to my goal in \(.applicationName)",
                "\(.applicationName) \(\.$goal) goal",
                "\(.applicationName) goal progress \(\.$period)"
            ],
            shortTitle: "Goal Progress",
            systemImageName: "target"
        )
        AppShortcut(
            intent: EnergyTodayIntent(),
            phrases: [
                "\(.applicationName) energy today",
                "How many calories have I burned in \(.applicationName)"
            ],
            shortTitle: "Energy Today",
            systemImageName: "flame.fill"
        )
        AppShortcut(
            intent: OpenRunCheckTabIntent(),
            phrases: [
                "Open \(\.$tab) in \(.applicationName)",
                "Show \(\.$tab) in \(.applicationName)"
            ],
            shortTitle: "Open Tab",
            systemImageName: "rectangle.stack"
        )
    }
}
