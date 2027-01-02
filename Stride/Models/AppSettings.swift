import Foundation

enum UnitSystem: String, CaseIterable, Identifiable {
    case metric
    case imperial

    var id: String { rawValue }

    var title: String {
        switch self {
        case .metric: String(localized: "Kilometers")
        case .imperial: String(localized: "Miles")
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
        case .system: String(localized: "System")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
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
        static let goalDefaultsMigrated = "goalDefaultsV2Migrated"
        static let suggestsGoalIncreases = "suggestsGoalIncreases"
        static let goalSuggestionSnoozes = "goalSuggestionSnoozes"
        static let bestStepStreak = "bestStepStreak"
        static let usesHealthWeight = "usesHealthWeight"
        static let healthWeight = "healthWeightKilograms"
        static let healthStepLength = "healthWalkingStepLengthMeters"
        static let bestStepStreakGoal = "bestStepStreakGoal"
        static let bestSleepStreak = "bestSleepStreak"
        static let bestSleepStreakGoalMinutes = "bestSleepStreakGoalMinutes"
        static let personalBests = "personalBests"
        static let raceGoal = "raceGoal"
        static let dismissedRaceEvents = "dismissedRaceEvents"
        static let pastRaces = "pastRaces"
        static let dismissedRaceSuggestions = "dismissedRaceSuggestions"
        static let yearReviewDismissed = "yearInReviewDismissedYear"
        static let hijriYearReviewDismissed = "yearInReviewDismissedHijriYear"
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
        case .sleep: "sleep"
        // Race has no widget.
        case .race: "run"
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

    /// Daily distance goals, stored in kilometres. Running and jogging have
    /// no goal (nil) until the person sets one.
    var runGoalKm: Double? {
        didSet { Self.store(runGoalKm, forKey: Keys.runGoalKm) }
    }

    var jogGoalKm: Double? {
        didSet { Self.store(jogGoalKm, forKey: Keys.jogGoalKm) }
    }

    var walkGoalKm: Double {
        didSet { UserDefaults.standard.set(walkGoalKm, forKey: Keys.walkGoalKm) }
    }

    private static func store(_ value: Double?, forKey key: String) {
        if let value {
            UserDefaults.standard.set(value, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    /// Weekly and monthly goals, keyed "steps.weekly", "run.monthly" and so on.
    /// Daily goals keep their own properties so existing settings carry over.
    /// A period without a saved goal uses the daily goal times
    /// `GoalPeriod.dailyMultiplier`.
    var periodGoals: [String: Double] {
        didSet { UserDefaults.standard.set(periodGoals, forKey: Keys.periodGoals) }
    }

    func stepGoal(_ period: GoalPeriod) -> Int {
        if period == .daily { return dailyStepGoal }
        return periodGoals["steps.\(period.rawValue)"].map(Int.init) ?? dailyStepGoal * period.dailyMultiplier
    }

    func setStepGoal(_ value: Int, for period: GoalPeriod) {
        if period == .daily {
            dailyStepGoal = value
        } else {
            periodGoals["steps.\(period.rawValue)"] = Double(value)
        }
    }

    /// Active energy goal in kcal. The default is the energy of walking the
    /// default daily steps at the person's weight.
    func energyGoal(_ period: GoalPeriod) -> Int {
        if let saved = periodGoals["energy.\(period.rawValue)"] { return Int(saved) }
        let daily = periodGoals["energy.\(GoalPeriod.daily.rawValue)"].map(Int.init)
            ?? GoalDefaults.dailyEnergyKcal(weightKilograms: weightKilograms)
        return daily * period.dailyMultiplier
    }

    func setEnergyGoal(_ value: Int, for period: GoalPeriod) {
        periodGoals["energy.\(period.rawValue)"] = Double(value)
    }

    /// Hours of sleep a night. One goal for every period: Week and Month
    /// compare the average night with it.
    var sleepGoalHours: Double {
        get { periodGoals["sleep.daily"] ?? GoalDefaults.sleepHours }
        set { periodGoals["sleep.daily"] = newValue }
    }

    /// Distance goal in km, or nil when there is none (running and jogging
    /// until the person sets one).
    func distanceGoalKm(for kind: ActivityKind, _ period: GoalPeriod) -> Double? {
        let daily = dailyGoalKm(for: kind)
        if period == .daily { return daily }
        return periodGoals["\(kind.rawValue).\(period.rawValue)"]
            ?? daily.map { $0 * Double(period.dailyMultiplier) }
    }

    /// Pass nil to remove the goal. Removing the walk goal brings back its default.
    func setDistanceGoalKm(_ value: Double?, for kind: ActivityKind, _ period: GoalPeriod) {
        guard period != .daily else {
            switch kind {
            case .run: runGoalKm = value
            case .jog: jogGoalKm = value
            case .walk: walkGoalKm = value ?? GoalDefaults.dailyWalkKm(strideMeters: walkStrideMeters)
            }
            return
        }
        periodGoals["\(kind.rawValue).\(period.rawValue)"] = value
    }

    func dailyGoalKm(for kind: ActivityKind) -> Double? {
        switch kind {
        case .run: runGoalKm
        case .jog: jogGoalKm
        case .walk: walkGoalKm
        }
    }

    /// Opt-in: offer a higher daily goal after it's met on most recent days.
    var suggestsGoalIncreases: Bool {
        didSet { UserDefaults.standard.set(suggestsGoalIncreases, forKey: Keys.suggestsGoalIncreases) }
    }

    /// Tab raw value → time (seconds since 1970) until which no higher goal
    /// is suggested for it, after a raise or a "Not now".
    var goalSuggestionSnoozes: [String: Double] {
        didSet { UserDefaults.standard.set(goalSuggestionSnoozes, forKey: Keys.goalSuggestionSnoozes) }
    }

    func isGoalSuggestionSnoozed(_ tab: ActivityTab, now: Date = .now) -> Bool {
        guard let until = goalSuggestionSnoozes[tab.rawValue] else { return false }
        return now.timeIntervalSince1970 < until
    }

    func snoozeGoalSuggestion(_ tab: ActivityTab, days: Int = GoalSuggestions.raiseWindow, now: Date = .now) {
        goalSuggestionSnoozes[tab.rawValue] = now.addingTimeInterval(Double(days) * 86_400).timeIntervalSince1970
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

    /// Longest step streak seen, kept past the year of history RunCheck
    /// reads. Only valid for `bestStepStreakGoal`; a new goal starts over.
    private(set) var bestStepStreak: Int {
        didSet { UserDefaults.standard.set(bestStepStreak, forKey: Keys.bestStepStreak) }
    }

    private(set) var bestStepStreakGoal: Int {
        didSet { UserDefaults.standard.set(bestStepStreakGoal, forKey: Keys.bestStepStreakGoal) }
    }

    /// The best streak to show for `streak`, worked out at today's goal.
    func bestStepStreak(for streak: StepStreak) -> Int {
        bestStepStreakGoal == dailyStepGoal ? max(bestStepStreak, streak.best) : streak.best
    }

    /// Remembers `streak`'s best for the current goal.
    func recordStepStreak(_ streak: StepStreak) {
        let best = bestStepStreak(for: streak)
        if bestStepStreakGoal != dailyStepGoal { bestStepStreakGoal = dailyStepGoal }
        if bestStepStreak != best { bestStepStreak = best }
    }

    /// Longest sleep streak seen, kept past the weeks of sleep RunCheck
    /// reads. Only valid for `bestSleepStreakGoalMinutes`; a new goal starts
    /// over.
    private(set) var bestSleepStreak: Int {
        didSet { UserDefaults.standard.set(bestSleepStreak, forKey: Keys.bestSleepStreak) }
    }

    private(set) var bestSleepStreakGoalMinutes: Int {
        didSet { UserDefaults.standard.set(bestSleepStreakGoalMinutes, forKey: Keys.bestSleepStreakGoalMinutes) }
    }

    private var sleepGoalMinutes: Int { Int((sleepGoalHours * 60).rounded()) }

    /// The best sleep streak to show for `streak`, at today's sleep goal.
    func bestSleepStreak(for streak: SleepStreak) -> Int {
        bestSleepStreakGoalMinutes == sleepGoalMinutes ? max(bestSleepStreak, streak.best) : streak.best
    }

    /// Remembers `streak`'s best for the current sleep goal.
    func recordSleepStreak(_ streak: SleepStreak) {
        let best = bestSleepStreak(for: streak)
        if bestSleepStreakGoalMinutes != sleepGoalMinutes { bestSleepStreakGoalMinutes = sleepGoalMinutes }
        if bestSleepStreak != best { bestSleepStreak = best }
    }

    /// Personal bests found so far (issue #35), kept past the year of
    /// history RunCheck reads.
    var personalBests: PersonalBests {
        didSet {
            guard personalBests != oldValue,
                  let data = try? JSONEncoder().encode(personalBests) else { return }
            UserDefaults.standard.set(data, forKey: Keys.personalBests)
        }
    }

    /// Races already run, newest first: the goal race once its day is over,
    /// and any added by hand.
    var pastRaces: [PastRace] {
        didSet {
            guard pastRaces != oldValue else { return }
            UserDefaults.standard.set(try? JSONEncoder().encode(pastRaces), forKey: Keys.pastRaces)
        }
    }

    /// Adds `race`, or replaces the one with its id.
    func savePastRace(_ race: PastRace) {
        var races = pastRaces.filter { $0.id != race.id }
        races.append(race)
        pastRaces = races.sorted { $0.date > $1.date }
    }

    /// Removes a race. The goal race goes too when it's the same one, or it
    /// would be added again.
    func deletePastRace(_ race: PastRace) {
        pastRaces.removeAll { $0.id == race.id }
        if let goal = raceGoal, race.matches(goal) { raceGoal = nil }
    }

    /// Start times of the runs turned down as races.
    var dismissedRaceSuggestions: Set<Date> {
        didSet {
            UserDefaults.standard.set(Array(dismissedRaceSuggestions), forKey: Keys.dismissedRaceSuggestions)
        }
    }

    /// The race being trained for, set in Settings → Goals → Race. One at a time.
    var raceGoal: RaceGoal? {
        didSet {
            guard raceGoal != oldValue else { return }
            if let raceGoal, let data = try? JSONEncoder().encode(raceGoal) {
                UserDefaults.standard.set(data, forKey: Keys.raceGoal)
            } else {
                UserDefaults.standard.removeObject(forKey: Keys.raceGoal)
            }
        }
    }

    /// The race being trained for, until a week after race day.
    var activeRace: RaceGoal? {
        guard let raceGoal, raceGoal.phase() != .expired else { return nil }
        return raceGoal
    }

    /// Events whose banner was closed on Summary.
    var dismissedRaceEvents: [String] {
        didSet { UserDefaults.standard.set(dismissedRaceEvents, forKey: Keys.dismissedRaceEvents) }
    }

    /// The Gregorian year whose Year in Review card was closed on Summary.
    var dismissedYearInReview: Int {
        didSet { UserDefaults.standard.set(dismissedYearInReview, forKey: Keys.yearReviewDismissed) }
    }

    /// The Hijri year whose Year in Review card was closed on Summary.
    var dismissedHijriYearInReview: Int {
        didSet { UserDefaults.standard.set(dismissedHijriYearInReview, forKey: Keys.hijriYearReviewDismissed) }
    }

    func isYearInReviewDismissed(_ key: YearInReview.Key) -> Bool {
        switch key.calendar {
        case .gregorian: dismissedYearInReview == key.year
        case .hijri: dismissedHijriYearInReview == key.year
        }
    }

    func dismissYearInReview(_ key: YearInReview.Key) {
        switch key.calendar {
        case .gregorian: dismissedYearInReview = key.year
        case .hijri: dismissedHijriYearInReview = key.year
        }
    }

    var dailyStepGoal: Int {
        didSet { UserDefaults.standard.set(dailyStepGoal, forKey: Keys.stepGoal) }
    }

    var unitSystem: UnitSystem {
        didSet { UserDefaults.standard.set(unitSystem.rawValue, forKey: Keys.units) }
    }

    var usesMetric: Bool { unitSystem == .metric }

    /// The weight typed in Settings. Used when Health has none, or when
    /// `usesHealthWeight` is off.
    var manualWeightKilograms: Double {
        didSet { UserDefaults.standard.set(manualWeightKilograms, forKey: Keys.weight) }
    }

    /// Use the latest body weight in Apple Health (issue #20). On by default.
    var usesHealthWeight: Bool {
        didSet { UserDefaults.standard.set(usesHealthWeight, forKey: Keys.usesHealthWeight) }
    }

    /// Latest body weight in Apple Health, kept between launches.
    private(set) var healthWeightKilograms: Double? {
        didSet { Self.store(healthWeightKilograms, forKey: Keys.healthWeight) }
    }

    /// Average walking step length in Apple Health over the last 30 days.
    private(set) var healthStepLengthMeters: Double? {
        didSet { Self.store(healthStepLengthMeters, forKey: Keys.healthStepLength) }
    }

    /// The weight for energy estimates: Health's when it's on and known,
    /// otherwise the one typed in Settings.
    var weightKilograms: Double {
        if usesHealthWeight, let healthWeightKilograms { return healthWeightKilograms }
        return manualWeightKilograms
    }

    /// True when `weightKilograms` comes from Apple Health.
    var weightIsFromHealth: Bool { usesHealthWeight && healthWeightKilograms != nil }

    /// Walking step length for step-based distances.
    var walkStrideMeters: Double {
        healthStepLengthMeters ?? ActivityKind.defaultWalkStrideMeters
    }

    static let healthWeightRange: ClosedRange<Double> = 25...300
    static let healthStepLengthRange: ClosedRange<Double> = 0.3...1.2

    /// Saves what Apple Health reported. Values outside a sane range are
    /// ignored, and nil (nothing in Health) clears the old value. A walk goal
    /// that was never set follows the new step length.
    func applyHealthBody(stepLengthMeters: Double?, weightKilograms: Double?) {
        let stride = stepLengthMeters.flatMap { Self.healthStepLengthRange.contains($0) ? $0 : nil }
        let weight = weightKilograms.flatMap { Self.healthWeightRange.contains($0) ? $0 : nil }
        if healthWeightKilograms != weight { healthWeightKilograms = weight }
        guard healthStepLengthMeters != stride else { return }
        healthStepLengthMeters = stride
        if UserDefaults.standard.object(forKey: Keys.walkGoalKm) == nil {
            walkGoalKm = GoalDefaults.dailyWalkKm(strideMeters: walkStrideMeters)
        }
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
            runMergeGapSeconds: runMergeGapSeconds,
            walkStrideMeters: walkStrideMeters
        )
    }

    /// Goals that applied before the 4,000-step defaults (1.4.0). Someone who
    /// had finished onboarding by then keeps these for any goal they never
    /// changed, so their goals don't move under them.
    private static let legacyDailyGoals: [String: Double] = [
        Keys.stepGoal: 10_000,
        Keys.runGoalKm: 3,
        Keys.jogGoalKm: 2,
        Keys.walkGoalKm: 3,
    ]

    private static let legacyPeriodGoals: [String: Double] = [
        "steps.weekly": 70_000, "steps.monthly": 300_000,
        "energy.daily": 400, "energy.weekly": 2_800, "energy.monthly": 12_000,
        "run.weekly": 15, "run.monthly": 60,
        "jog.weekly": 10, "jog.monthly": 40,
        "walk.weekly": 20, "walk.monthly": 80,
    ]

    /// Runs once per install. New installs only record that it ran.
    static func migrateGoalDefaults(_ defaults: UserDefaults, existingUser: Bool) {
        guard !defaults.bool(forKey: Keys.goalDefaultsMigrated) else { return }
        defaults.set(true, forKey: Keys.goalDefaultsMigrated)
        guard existingUser else { return }
        for (key, value) in legacyDailyGoals where defaults.object(forKey: key) == nil {
            if key == Keys.stepGoal {
                defaults.set(Int(value), forKey: key)
            } else {
                defaults.set(value, forKey: key)
            }
        }
        var periods = (defaults.dictionary(forKey: Keys.periodGoals) as? [String: Double]) ?? [:]
        for (key, value) in legacyPeriodGoals where periods[key] == nil {
            periods[key] = value
        }
        defaults.set(periods, forKey: Keys.periodGoals)
    }

    init() {
        let defaults = UserDefaults.standard
        let completedOnboarding = defaults.bool(forKey: Keys.onboarding)
        Self.migrateGoalDefaults(defaults, existingUser: completedOnboarding)
        hasCompletedOnboarding = completedOnboarding
        dailyStepGoal = (defaults.object(forKey: Keys.stepGoal) as? Int) ?? GoalDefaults.dailySteps
        bestStepStreak = defaults.integer(forKey: Keys.bestStepStreak)
        bestStepStreakGoal = defaults.integer(forKey: Keys.bestStepStreakGoal)
        bestSleepStreak = defaults.integer(forKey: Keys.bestSleepStreak)
        bestSleepStreakGoalMinutes = defaults.integer(forKey: Keys.bestSleepStreakGoalMinutes)
        personalBests = defaults.data(forKey: Keys.personalBests)
            .flatMap { try? JSONDecoder().decode(PersonalBests.self, from: $0) } ?? PersonalBests()
        raceGoal = defaults.data(forKey: Keys.raceGoal)
            .flatMap { try? JSONDecoder().decode(RaceGoal.self, from: $0) }
        dismissedRaceEvents = defaults.stringArray(forKey: Keys.dismissedRaceEvents) ?? []
        pastRaces = defaults.data(forKey: Keys.pastRaces)
            .flatMap { try? JSONDecoder().decode([PastRace].self, from: $0) } ?? []
        dismissedRaceSuggestions = Set((defaults.array(forKey: Keys.dismissedRaceSuggestions) as? [Date]) ?? [])
        dismissedYearInReview = defaults.integer(forKey: Keys.yearReviewDismissed)
        dismissedHijriYearInReview = defaults.integer(forKey: Keys.hijriYearReviewDismissed)
        unitSystem = UnitSystem(rawValue: defaults.string(forKey: Keys.units) ?? "") ?? .metric
        appearance = AppAppearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        manualWeightKilograms = (defaults.object(forKey: Keys.weight) as? Double) ?? 70
        usesHealthWeight = (defaults.object(forKey: Keys.usesHealthWeight) as? Bool) ?? true
        healthWeightKilograms = defaults.object(forKey: Keys.healthWeight) as? Double
        healthStepLengthMeters = defaults.object(forKey: Keys.healthStepLength) as? Double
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
        runGoalKm = defaults.object(forKey: Keys.runGoalKm) as? Double
        jogGoalKm = defaults.object(forKey: Keys.jogGoalKm) as? Double
        walkGoalKm = (defaults.object(forKey: Keys.walkGoalKm) as? Double)
            ?? GoalDefaults.dailyWalkKm(
                strideMeters: (defaults.object(forKey: Keys.healthStepLength) as? Double)
                    ?? ActivityKind.defaultWalkStrideMeters
            )
        periodGoals = (defaults.dictionary(forKey: Keys.periodGoals) as? [String: Double]) ?? [:]
        suggestsGoalIncreases = defaults.bool(forKey: Keys.suggestsGoalIncreases)
        goalSuggestionSnoozes = (defaults.dictionary(forKey: Keys.goalSuggestionSnoozes) as? [String: Double]) ?? [:]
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
    /// Walking step length for distances worked out from steps.
    var walkStrideMeters: Double = ActivityKind.defaultWalkStrideMeters

    func strideMeters(for kind: ActivityKind) -> Double {
        kind == .walk ? walkStrideMeters : kind.strideMeters
    }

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
