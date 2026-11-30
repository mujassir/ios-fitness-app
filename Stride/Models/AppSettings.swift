import Foundation

enum UnitSystem: String, CaseIterable, Identifiable {
    case metric
    case imperial

    var id: String { rawValue }

    var title: String {
        switch self {
        case .metric: "Kilometers"
        case .imperial: "Miles"
        }
    }
}

/// Light or dark look for the whole app. System follows the iPhone's setting.
enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

@Observable
final class AppSettings {
    private enum Keys {
        static let onboarding = "hasCompletedOnboarding"
        static let chosenTabs = "hasChosenPreferredTabs"
        static let stepGoal = "dailyStepGoal"
        static let units = "unitSystem"
        static let appearance = "appearance"
        static let weight = "weightKilograms"
        static let autoPause = "autoPause"
        static let jogMinSpeedKmh = "jogMinSpeedKmh"
        static let runMinSpeedKmh = "runMinSpeedKmh"
        static let walkMinSessionMinutes = "walkMinSessionMinutes"
        static let jogMinSessionMinutes = "jogMinSessionMinutes"
        static let runMinSessionMinutes = "runMinSessionMinutes"
        static let walkMergeGapSeconds = "walkMergeGapSeconds"
        static let jogMergeGapSeconds = "jogMergeGapSeconds"
        static let runMergeGapSeconds = "runMergeGapSeconds"
        static let enabledTabs = "enabledActivityTabs"
        static let tabOrder = "activityTabOrder"
        static let runGoalKm = "runDailyGoalKm"
        static let jogGoalKm = "jogDailyGoalKm"
        static let walkGoalKm = "walkDailyGoalKm"
        static let periodGoals = "periodGoals"
        static let celebratedGoals = "celebratedGoalKeys"
    }

    /// App Group shared with the Home Screen widget extension.
    static let appGroupID = RunCheckAppGroup.id

    static func widgetColorName(for tab: ActivityTab) -> String {
        switch tab {
        case .run: "run"
        case .jog: "jog"
        case .walk: "walk"
        case .stepper: "steps"
        case .energy: "energy"
        }
    }

    var appearance: AppAppearance {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    /// Optional bottom tabs the person turned on. Steps by default for new installs.
    var enabledTabs: Set<ActivityTab> {
        didSet {
            let values = enabledTabs.map(\.rawValue).sorted()
            UserDefaults.standard.set(values, forKey: Keys.enabledTabs)
            Self.sharedDefaults?.set(values, forKey: Keys.enabledTabs)
        }
    }

    /// True after the first-launch mode picker (or migration for existing users).
    var hasChosenPreferredTabs: Bool {
        didSet {
            UserDefaults.standard.set(hasChosenPreferredTabs, forKey: Keys.chosenTabs)
            Self.sharedDefaults?.set(hasChosenPreferredTabs, forKey: Keys.chosenTabs)
        }
    }

    /// One-shot celebration keys: `celebrated.<tab>.<period>.<anchor>`.
    var celebratedGoalKeys: Set<String> {
        didSet {
            UserDefaults.standard.set(Array(celebratedGoalKeys).sorted(), forKey: Keys.celebratedGoals)
        }
    }

    private static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: RunCheckAppGroup.id)
    }

    /// Order of the optional tabs in the tab bar, rings, goals and widgets.
    /// Holds every tab, on or off.
    var tabOrder: [ActivityTab] {
        didSet {
            let values = tabOrder.map(\.rawValue)
            UserDefaults.standard.set(values, forKey: Keys.tabOrder)
            Self.sharedDefaults?.set(values, forKey: Keys.tabOrder)
        }
    }

    /// Tabs that are on, in the chosen order.
    var orderedEnabledTabs: [ActivityTab] {
        tabOrder.filter(isTabEnabled)
    }

    func moveTabs(from source: IndexSet, to destination: Int) {
        tabOrder.move(fromOffsets: source, toOffset: destination)
    }

    /// Keeps a saved order and adds any tab it doesn't mention yet, such
    /// as one added in a later version.
    static func normalizedTabOrder(_ saved: [String]?) -> [ActivityTab] {
        var order = (saved ?? []).compactMap(ActivityTab.init(rawValue:))
        order = order.enumerated().filter { index, tab in order.firstIndex(of: tab) == index }.map(\.element)
        order += ActivityTab.allCases.filter { !order.contains($0) }
        return order
    }

    func isTabEnabled(_ tab: ActivityTab) -> Bool {
        enabledTabs.contains(tab)
    }

    func setTab(_ tab: ActivityTab, enabled: Bool) {
        if enabled {
            enabledTabs.insert(tab)
        } else {
            enabledTabs.remove(tab)
        }
    }

    /// Daily distance goals, stored in kilometres.
    var runGoalKm: Double {
        didSet { UserDefaults.standard.set(runGoalKm, forKey: Keys.runGoalKm) }
    }

    var jogGoalKm: Double {
        didSet { UserDefaults.standard.set(jogGoalKm, forKey: Keys.jogGoalKm) }
    }

    var walkGoalKm: Double {
        didSet { UserDefaults.standard.set(walkGoalKm, forKey: Keys.walkGoalKm) }
    }

    /// Weekly and monthly goals, keyed "steps.weekly", "run.monthly" and so on.
    /// Daily goals keep their own properties so existing settings carry over.
    var periodGoals: [String: Double] {
        didSet { UserDefaults.standard.set(periodGoals, forKey: Keys.periodGoals) }
    }

    func stepGoal(_ period: GoalPeriod) -> Int {
        if period == .daily { return dailyStepGoal }
        return periodGoals["steps.\(period.rawValue)"].map(Int.init) ?? period.defaultSteps
    }

    func setStepGoal(_ value: Int, for period: GoalPeriod) {
        if period == .daily {
            dailyStepGoal = value
        } else {
            periodGoals["steps.\(period.rawValue)"] = Double(value)
        }
    }

    /// Active energy goal in kcal.
    func energyGoal(_ period: GoalPeriod) -> Int {
        periodGoals["energy.\(period.rawValue)"].map(Int.init) ?? period.defaultEnergy
    }

    func setEnergyGoal(_ value: Int, for period: GoalPeriod) {
        periodGoals["energy.\(period.rawValue)"] = Double(value)
    }

    func distanceGoalKm(for kind: ActivityKind, _ period: GoalPeriod) -> Double {
        if period == .daily { return dailyGoalKm(for: kind) }
        return periodGoals["\(kind.rawValue).\(period.rawValue)"] ?? period.defaultDistanceKm(for: kind)
    }

    func setDistanceGoalKm(_ value: Double, for kind: ActivityKind, _ period: GoalPeriod) {
        guard period != .daily else {
            switch kind {
            case .run: runGoalKm = value
            case .jog: jogGoalKm = value
            case .walk: walkGoalKm = value
            }
            return
        }
        periodGoals["\(kind.rawValue).\(period.rawValue)"] = value
    }

    func dailyGoalKm(for kind: ActivityKind) -> Double {
        switch kind {
        case .run: runGoalKm
        case .jog: jogGoalKm
        case .walk: walkGoalKm
        }
    }

    var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarding)
            Self.sharedDefaults?.set(hasCompletedOnboarding, forKey: Keys.onboarding)
        }
    }

    func hasCelebrated(_ key: String) -> Bool {
        celebratedGoalKeys.contains(key)
    }

    func markCelebrated(_ key: String) {
        celebratedGoalKeys.insert(key)
    }

    static func celebrationKey(tab: ActivityTab, period: GoalPeriod, anchor: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        switch period {
        case .daily:
            formatter.dateFormat = "yyyy-MM-dd"
        case .weekly:
            formatter.dateFormat = "yyyy-MM-dd"
        case .monthly:
            formatter.dateFormat = "yyyy-MM"
        }
        return "celebrated.\(tab.rawValue).\(period.rawValue).\(formatter.string(from: anchor))"
    }

    var dailyStepGoal: Int {
        didSet { UserDefaults.standard.set(dailyStepGoal, forKey: Keys.stepGoal) }
    }

    var unitSystem: UnitSystem {
        didSet { UserDefaults.standard.set(unitSystem.rawValue, forKey: Keys.units) }
    }

    var usesMetric: Bool { unitSystem == .metric }

    var weightKilograms: Double {
        didSet { UserDefaults.standard.set(weightKilograms, forKey: Keys.weight) }
    }

    var autoPause: Bool {
        didSet { UserDefaults.standard.set(autoPause, forKey: Keys.autoPause) }
    }

    var jogMinSpeedKmh: Double {
        didSet {
            UserDefaults.standard.set(jogMinSpeedKmh, forKey: Keys.jogMinSpeedKmh)
            if jogMinSpeedKmh > runMinSpeedKmh {
                runMinSpeedKmh = jogMinSpeedKmh
            }
        }
    }

    var runMinSpeedKmh: Double {
        didSet {
            UserDefaults.standard.set(runMinSpeedKmh, forKey: Keys.runMinSpeedKmh)
            if runMinSpeedKmh < jogMinSpeedKmh {
                jogMinSpeedKmh = runMinSpeedKmh
            }
        }
    }

    var walkMinSessionMinutes: Double {
        didSet { UserDefaults.standard.set(walkMinSessionMinutes, forKey: Keys.walkMinSessionMinutes) }
    }

    var jogMinSessionMinutes: Double {
        didSet { UserDefaults.standard.set(jogMinSessionMinutes, forKey: Keys.jogMinSessionMinutes) }
    }

    var runMinSessionMinutes: Double {
        didSet { UserDefaults.standard.set(runMinSessionMinutes, forKey: Keys.runMinSessionMinutes) }
    }

    var walkMergeGapSeconds: Double {
        didSet { UserDefaults.standard.set(walkMergeGapSeconds, forKey: Keys.walkMergeGapSeconds) }
    }

    var jogMergeGapSeconds: Double {
        didSet { UserDefaults.standard.set(jogMergeGapSeconds, forKey: Keys.jogMergeGapSeconds) }
    }

    var runMergeGapSeconds: Double {
        didSet { UserDefaults.standard.set(runMergeGapSeconds, forKey: Keys.runMergeGapSeconds) }
    }

    var detection: ActivityDetectionSettings {
        ActivityDetectionSettings(
            jogMinSpeedKmh: jogMinSpeedKmh,
            runMinSpeedKmh: runMinSpeedKmh,
            walkMinSessionMinutes: walkMinSessionMinutes,
            jogMinSessionMinutes: jogMinSessionMinutes,
            runMinSessionMinutes: runMinSessionMinutes,
            walkMergeGapSeconds: walkMergeGapSeconds,
            jogMergeGapSeconds: jogMergeGapSeconds,
            runMergeGapSeconds: runMergeGapSeconds
        )
    }

    init() {
        let defaults = UserDefaults.standard
        let completedOnboarding = defaults.bool(forKey: Keys.onboarding)
        hasCompletedOnboarding = completedOnboarding
        dailyStepGoal = (defaults.object(forKey: Keys.stepGoal) as? Int) ?? 10_000
        unitSystem = UnitSystem(rawValue: defaults.string(forKey: Keys.units) ?? "") ?? .metric
        appearance = AppAppearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        weightKilograms = (defaults.object(forKey: Keys.weight) as? Double) ?? 70
        if defaults.object(forKey: Keys.autoPause) == nil {
            autoPause = true
        } else {
            autoPause = defaults.bool(forKey: Keys.autoPause)
        }
        jogMinSpeedKmh = (defaults.object(forKey: Keys.jogMinSpeedKmh) as? Double) ?? 5
        runMinSpeedKmh = (defaults.object(forKey: Keys.runMinSpeedKmh) as? Double) ?? 8
        walkMinSessionMinutes = (defaults.object(forKey: Keys.walkMinSessionMinutes) as? Double) ?? 10
        jogMinSessionMinutes = (defaults.object(forKey: Keys.jogMinSessionMinutes) as? Double) ?? 5
        runMinSessionMinutes = (defaults.object(forKey: Keys.runMinSessionMinutes) as? Double) ?? 5
        walkMergeGapSeconds = (defaults.object(forKey: Keys.walkMergeGapSeconds) as? Double) ?? 120
        jogMergeGapSeconds = (defaults.object(forKey: Keys.jogMergeGapSeconds) as? Double) ?? 30
        runMergeGapSeconds = (defaults.object(forKey: Keys.runMergeGapSeconds) as? Double) ?? 10
        if let saved = defaults.stringArray(forKey: Keys.enabledTabs) {
            enabledTabs = Set(saved.compactMap(ActivityTab.init(rawValue:)))
        } else if completedOnboarding {
            // Existing install that never wrote tabs — keep the old Running default.
            enabledTabs = ActivityTab.legacyDefaultEnabled
            defaults.set(ActivityTab.legacyDefaultEnabled.map(\.rawValue).sorted(), forKey: Keys.enabledTabs)
        } else {
            enabledTabs = ActivityTab.defaultEnabled
        }
        if defaults.object(forKey: Keys.chosenTabs) != nil {
            hasChosenPreferredTabs = defaults.bool(forKey: Keys.chosenTabs)
        } else if completedOnboarding {
            // Already onboarding-complete before the picker existed — don't re-prompt.
            hasChosenPreferredTabs = true
            defaults.set(true, forKey: Keys.chosenTabs)
        } else {
            hasChosenPreferredTabs = false
        }
        tabOrder = Self.normalizedTabOrder(defaults.stringArray(forKey: Keys.tabOrder))
        celebratedGoalKeys = Set(defaults.stringArray(forKey: Keys.celebratedGoals) ?? [])
        runGoalKm = (defaults.object(forKey: Keys.runGoalKm) as? Double) ?? 3
        jogGoalKm = (defaults.object(forKey: Keys.jogGoalKm) as? Double) ?? 2
        walkGoalKm = (defaults.object(forKey: Keys.walkGoalKm) as? Double) ?? 3
        periodGoals = (defaults.dictionary(forKey: Keys.periodGoals) as? [String: Double]) ?? [:]
        // Init doesn't run didSet — mirror tabs into the App Group for widgets.
        Self.sharedDefaults?.set(enabledTabs.map(\.rawValue).sorted(), forKey: Keys.enabledTabs)
        Self.sharedDefaults?.set(tabOrder.map(\.rawValue), forKey: Keys.tabOrder)
        Self.sharedDefaults?.set(hasChosenPreferredTabs, forKey: Keys.chosenTabs)
    }
}

struct ActivityDetectionSettings: Hashable, Sendable {
    var jogMinSpeedKmh: Double
    var runMinSpeedKmh: Double
    var walkMinSessionMinutes: Double
    var jogMinSessionMinutes: Double
    var runMinSessionMinutes: Double
    var walkMergeGapSeconds: Double
    var jogMergeGapSeconds: Double
    var runMergeGapSeconds: Double

    func kind(fromSpeedKmh kmh: Double) -> ActivityKind {
        if kmh >= runMinSpeedKmh { return .run }
        if kmh >= jogMinSpeedKmh { return .jog }
        return .walk
    }

    func minSessionDuration(for kind: ActivityKind) -> TimeInterval {
        switch kind {
        case .walk: walkMinSessionMinutes * 60
        case .jog: jogMinSessionMinutes * 60
        case .run: runMinSessionMinutes * 60
        }
    }

    func mergeGap(for kind: ActivityKind) -> TimeInterval {
        switch kind {
        case .walk: walkMergeGapSeconds
        case .jog: jogMergeGapSeconds
        case .run: runMergeGapSeconds
        }
    }

    func allowsInterruption(_ interruption: ActivityKind?, for kind: ActivityKind) -> Bool {
        switch kind {
        case .walk:
            return interruption == nil
        case .jog:
            return interruption == nil || interruption == .walk
        case .run:
            return interruption == nil || interruption == .walk || interruption == .jog
        }
    }

    /// Slow indoor shuffling stays a walk for tiles, but sessions need a real walking pace.
    var walkSessionMinSpeedKmh: Double {
        min(3.2, max(2.8, jogMinSpeedKmh * 0.64))
    }

    func isListable(_ session: HealthActivitySession) -> Bool {
        guard session.duration >= minSessionDuration(for: session.kind) else { return false }
        if session.kind == .walk {
            return session.looksLikeDisciplinedWalk(minSpeedKmh: walkSessionMinSpeedKmh)
        }
        return true
    }
}
