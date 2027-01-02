import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var goalPeriod: GoalPeriod = .daily
    @State private var isReorderingTabs = false
    @State private var showsNoSleepAlert = false
    @State private var isCheckingSleep = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                } header: {
                    ScreenTitle(String(localized: "Settings"))
                        .textCase(nil)
                        .padding(.leading, -20)
                }
                .listSectionSpacing(.compact)

                tabsSection
                goalPeriodSection
                goalsSection
                highlightsSection
                preferencesSection
                healthSection
                aboutSection
            }
            .navigationTitle("Settings")
            .tint(Palette.accent)
            .alert("No sleep data", isPresented: $showsNoSleepAlert) {
                Button("Add Anyway") { model.settings.setTab(.sleep, enabled: true) }
                Button("Open Health") { model.health.openHealthApp() }
                Button("Not Now", role: .cancel) {}
            } message: {
                Text("RunCheck can't find any sleep in Apple Health from the last 90 days. Sleep is recorded by an Apple Watch worn to bed, the iPhone Sleep Focus schedule, or another sleep app. If it's there, check that Sleep is turned on in Health → your profile → Apps → RunCheck. Add the Sleep tab anyway?")
            }
            .neutralAlertTint()
            .toolbar(.hidden, for: .navigationBar)
            .contentMargins(.top, 8, for: .scrollContent)
            // Cards as wide as the ones on the other tabs.
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .clearsTabBar()
        }
    }

    // MARK: Sections

    private var tabsSection: some View {
        Section {
            ForEach(model.settings.tabOrder) { tab in
                Toggle(isOn: Binding(
                    get: { model.settings.isTabEnabled(tab) },
                    set: { setTab(tab, enabled: $0) }
                )) {
                    Label {
                        Text(tab.title)
                    } icon: {
                        Image(systemName: tab.symbol)
                            .foregroundStyle(tab.color)
                    }
                }
                .tint(tab.color)
            }
            .onMove { source, destination in
                withAnimation { model.settings.moveTabs(from: source, to: destination) }
            }
        } header: {
            HStack {
                Text("Tabs")
                Spacer()
                Button(isReorderingTabs ? "Done" : "Reorder") {
                    withAnimation { isReorderingTabs.toggle() }
                }
                .font(.subheadline.weight(.semibold))
                .textCase(nil)
            }
        } footer: {
            Text("Turning a tab off also hides its ring and its goal below.")
        }
        .environment(\.editMode, .constant(isReorderingTabs ? .active : .inactive))
    }

    /// The period picker sits above the goals card, as it does on the other
    /// tabs, so it needs its own section.
    private var goalPeriodSection: some View {
        Section {
            CapsuleSegmentedPicker(
                items: GoalPeriod.allCases,
                selection: $goalPeriod,
                title: \.title
            )
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .accessibilityLabel("Goal period")
        } header: {
            Text("Goals")
        }
        .listSectionSpacing(8)
    }

    private var goalsSection: some View {
        Section {
            ForEach(goalTabs) { tab in
                goalRow(tab)
            }

            if model.settings.isTabEnabled(.race) {
                RaceGoalRow()
            }

            Toggle(isOn: Bindable(model.settings).suggestsGoalIncreases) {
                SettingsLabel("Suggest Higher Goals", symbol: "arrow.up.circle.fill")
            }
        } footer: {
            Text("Suggests a goal about 10% higher when you keep meeting a daily one.")
        }
    }

    private var highlightsSection: some View {
        Section("Highlights") {
            NavigationLink {
                PersonalBestsView()
            } label: {
                SettingsLabel("Personal bests", symbol: "trophy.fill", color: .yellow)
            }
            NavigationLink {
                YearInReviewView()
            } label: {
                SettingsLabel("Year in Review", symbol: "sparkles")
            }
        }
    }

    private var preferencesSection: some View {
        Section("Preferences") {
            Picker(selection: Bindable(model.settings).appearance) {
                ForEach(AppAppearance.allCases) { Text($0.title).tag($0) }
            } label: {
                SettingsLabel("Appearance", symbol: "circle.lefthalf.filled")
            }
            .pickerStyle(.menu)
            .tint(Color.secondary)

            Picker(selection: Bindable(model.settings).unitSystem) {
                ForEach(UnitSystem.allCases) { Text($0.title).tag($0) }
            } label: {
                SettingsLabel("Distance units", symbol: "ruler.fill")
            }
            .pickerStyle(.menu)
            .tint(Color.secondary)

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                SettingsRow("Language", symbol: "globe", value: currentLanguageName, opensOutside: true)
            }
            .accessibilityHint("Opens RunCheck in iPhone Settings. Tap Language there to pick English or Arabic.")

            NavigationLink {
                BodySettingsView()
            } label: {
                SettingsRow("Body", symbol: "figure.stand", value: bodySummary)
            }

            NavigationLink {
                SpeedSettingsView()
            } label: {
                SettingsLabel("Walk, jog and run speeds", symbol: "speedometer")
            }
        }
    }

    private var healthSection: some View {
        Section("Apple Health") {
            Button {
                if model.health.isAuthorized {
                    model.health.openHealthApp()
                } else {
                    Task {
                        await model.health.requestAuthorization()
                        await model.refresh()
                    }
                }
            } label: {
                SettingsRow(
                    "Health access",
                    symbol: "heart.fill",
                    color: .pink,
                    value: healthStatus,
                    opensOutside: model.health.isAuthorized,
                    isWorking: model.health.isRequesting
                )
            }
            .disabled(model.health.isRequesting || !model.health.isAvailable)
            if let message = model.health.lastError {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }

    private var aboutSection: some View {
        Section {
            if AppReviewEligibility.showsRateLink(openDayCount: model.reviews.openDayCount) {
                Link(destination: UpdateChecker.writeReviewURL) {
                    SettingsRow("Rate RunCheck", symbol: "star.fill", color: .yellow, opensOutside: true)
                }
            }
            NavigationLink {
                WhatsNewHistoryView()
            } label: {
                SettingsLabel("What\u{2019}s New", symbol: "gift.fill")
            }
            NavigationLink {
                MoreAppsView()
            } label: {
                SettingsLabel("More from Mujassir", symbol: "square.grid.2x2.fill")
            }
            if let version = model.updates.availableVersion {
                Button {
                    model.updates.openAppStore()
                } label: {
                    SettingsRow("Update to \(version)", symbol: "arrow.down.circle.fill", opensOutside: true)
                }
            } else {
                Button {
                    Task { await model.updates.check(force: true) }
                } label: {
                    SettingsRow(
                        "Check for Updates",
                        symbol: "arrow.triangle.2.circlepath",
                        value: updateStatus,
                        isWorking: model.updates.status == .checking
                    )
                }
                .disabled(model.updates.status == .checking)
            }
            Link(destination: URL(string: "https://mujassir.com/runcheck/privacy")!) {
                SettingsRow("Privacy Policy", symbol: "lock.fill", opensOutside: true)
            }
            Link(destination: URL(string: "https://mujassir.com/runcheck/support")!) {
                SettingsRow("Support", symbol: "questionmark.circle.fill", opensOutside: true)
            }
        } header: {
            Text("About")
        } footer: {
            Text(verbatim: "RunCheck \(model.updates.currentVersion)")
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
        }
    }

    private var bodySummary: String {
        let metric = model.settings.usesMetric
        let weight = Formatters.bodyWeight(model.settings.weightKilograms, metric: metric)
        let step = Formatters.stepLength(model.settings.walkStrideMeters, metric: metric)
        return String(localized: "\(weight), \(step) step", comment: "Body weight and walking step length, e.g. 70 kg, 76 cm step")
    }

    private var healthStatus: String {
        if model.health.isRequesting { return String(localized: "Waiting for Health…") }
        guard model.health.isAvailable else { return String(localized: "Not available") }
        return model.health.isAuthorized ? String(localized: "Set up") : String(localized: "Not set up")
    }

    private var updateStatus: String? {
        switch model.updates.status {
        case .checking: String(localized: "Checking\u{2026}")
        case .upToDate: String(localized: "Up to date")
        case .failed: String(localized: "Couldn\u{2019}t check")
        case .idle: nil
        }
    }

    // MARK: Goals

    private func goalLabel(_ title: String, _ value: String, tab: ActivityTab, isSet: Bool = true, note: String? = nil) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(value)
                    .font(.title3.bold().monospacedDigit())
                    .foregroundStyle(isSet ? tab.color : Color.secondary)
                if let note {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: tab.symbol)
                .foregroundStyle(tab.color)
        }
    }

    /// Turning Sleep on first checks Health has some sleep, and asks
    /// before adding an empty tab.
    private func setTab(_ tab: ActivityTab, enabled: Bool) {
        guard tab == .sleep, enabled else {
            model.settings.setTab(tab, enabled: enabled)
            return
        }
        guard !isCheckingSleep else { return }
        isCheckingSleep = true
        Task {
            // Ask for Sleep access first if it was never answered.
            await model.health.requestAuthorizationIfNeeded()
            let hasSleep = await model.health.hasRecentSleep()
            isCheckingSleep = false
            if hasSleep {
                model.settings.setTab(.sleep, enabled: true)
                await model.health.refreshSleep()
            } else {
                showsNoSleepAlert = true
            }
        }
    }

    /// Goals follow the tabs that are turned on, in their order. Steps shows
    /// when no tab is on, because Summary then falls back to a steps ring.
    /// Sleep has one goal per night, so it shows under Daily only.
    private var goalTabs: [ActivityTab] {
        let settings = model.settings
        let rings = SummaryRings.shownTabs(settings)
        return settings.tabOrder.filter {
            rings.contains($0)
                || ($0 == .sleep && settings.isTabEnabled(.sleep) && goalPeriod == .daily)
        }
    }

    /// What tonight's sleep calls for: the goal, plus extra after an active
    /// day, plus some of the sleep debt. Tonight is filed under tomorrow.
    private var tonightsNeed: SleepNeed {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        return SleepInsights.need(
            for: tomorrow,
            nights: model.health.sleepNights,
            days: model.health.dailyMetrics,
            goalHours: model.settings.sleepGoalHours
        )
    }

    /// "Sleep needed tonight: 9h (+1h sleep debt)".
    private var sleepNeededText: String {
        let need = tonightsNeed
        let total = Formatters.sleepDuration(need.total)
        var extras: [String] = []
        if need.activity > 0 {
            extras.append(String(localized: "+\(Formatters.sleepDuration(need.activity)) active day"))
        }
        if need.debt > 0 {
            extras.append(String(localized: "+\(Formatters.sleepDuration(need.debt)) sleep debt"))
        }
        guard !extras.isEmpty else {
            return String(localized: "Sleep needed tonight: \(total)")
        }
        return String(localized: "Sleep needed tonight: \(total) (\(extras.formatted(.list(type: .and))))")
    }

    @ViewBuilder
    private func goalRow(_ tab: ActivityTab) -> some View {
        switch tab.focus {
        case .kind(let kind):
            if let goal = model.settings.distanceGoalKm(for: kind, goalPeriod) {
                Stepper(
                    value: distanceGoalBinding(kind),
                    in: goalPeriod.distanceRangeKm,
                    step: goalPeriod.distanceIncrementKm
                ) {
                    goalLabel(goalTitle(kind), goalDistance(goal), tab: tab)
                }
                .swipeActions {
                    if kind != .walk {
                        Button("Remove", role: .destructive) {
                            model.settings.setDistanceGoalKm(nil, for: kind, goalPeriod)
                        }
                    }
                }
            } else {
                HStack {
                    goalLabel(goalTitle(kind), String(localized: "No goal"), tab: tab, isSet: false)
                    Spacer()
                    Button("Set Goal") {
                        model.settings.setDistanceGoalKm(startingGoalKm(kind), for: kind, goalPeriod)
                    }
                    .buttonStyle(.bordered)
                    .tint(kind.color)
                }
            }
        case .energy:
            Stepper(
                value: energyGoalBinding,
                in: goalPeriod.energyRange,
                step: goalPeriod.energyIncrement
            ) {
                goalLabel(
                    String(localized: "Energy"),
                    String(localized: "\(Formatters.steps(model.settings.energyGoal(goalPeriod))) kcal"),
                    tab: .energy
                )
            }
        case .sleep:
            Stepper(
                value: Bindable(model.settings).sleepGoalHours,
                in: GoalDefaults.sleepHoursRange,
                step: GoalDefaults.sleepHoursIncrement
            ) {
                goalLabel(
                    String(localized: "Sleep per night"),
                    Formatters.sleepDuration(model.settings.sleepGoalHours * 3600),
                    tab: .sleep,
                    note: sleepNeededText
                )
            }
        case .race:
            // The race is set in its own row, `RaceGoalRow`.
            EmptyView()
        case .steps, .summary:
            Stepper(
                value: stepGoalBinding,
                in: goalPeriod.stepRange,
                step: goalPeriod.stepIncrement
            ) {
                goalLabel(String(localized: "Steps"), Formatters.steps(model.settings.stepGoal(goalPeriod)), tab: .stepper)
            }
        }
    }

    private var energyGoalBinding: Binding<Int> {
        Binding(
            get: { model.settings.energyGoal(goalPeriod) },
            set: { model.settings.setEnergyGoal($0, for: goalPeriod) }
        )
    }

    private var stepGoalBinding: Binding<Int> {
        Binding(
            get: { model.settings.stepGoal(goalPeriod) },
            set: { model.settings.setStepGoal($0, for: goalPeriod) }
        )
    }

    private func distanceGoalBinding(_ kind: ActivityKind) -> Binding<Double> {
        Binding(
            get: { model.settings.distanceGoalKm(for: kind, goalPeriod) ?? GoalDefaults.suggestedDistanceKm(goalPeriod) },
            set: { model.settings.setDistanceGoalKm($0, for: kind, goalPeriod) }
        )
    }

    /// A new running or jogging goal starts from the last 30 days of that
    /// kind, or from the walk-sized default when there's no history.
    private func startingGoalKm(_ kind: ActivityKind) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let days = (1...GoalSuggestions.historyDays).compactMap {
            calendar.date(byAdding: .day, value: -$0, to: today)
        }
        let meters = days.map { day in
            model.health.stats(
                on: day,
                detection: model.settings.detection,
                weightKilograms: model.settings.weightKilograms
            ).byKind[kind]?.distanceMeters ?? 0
        }
        return GoalSuggestions.startingDistanceKm(dailyMeters: meters, period: goalPeriod)
            ?? GoalDefaults.suggestedDistanceKm(goalPeriod)
    }

    private func goalTitle(_ kind: ActivityKind) -> String {
        switch kind {
        case .run: String(localized: "Running")
        case .jog: String(localized: "Jogging")
        case .walk: String(localized: "Walk")
        }
    }

    private func goalDistance(_ km: Double) -> String {
        Formatters.distance(km * 1000, metric: model.settings.usesMetric)
    }

    /// The language RunCheck is showing, in that language (e.g. "العربية").
    private var currentLanguageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        let locale = Locale(identifier: code)
        return locale.localizedString(forLanguageCode: code)?.localizedCapitalized ?? code
    }
}

// MARK: - Rows

/// A settings row's icon and title. Rows that aren't about one activity use
/// the accent, so activity colours keep their meaning.
private struct SettingsLabel: View {
    let title: LocalizedStringKey
    let symbol: String
    let color: Color

    init(_ title: LocalizedStringKey, symbol: String, color: Color = Palette.accent) {
        self.title = title
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        Label {
            Text(title)
                .foregroundStyle(Color.primary)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(color)
        }
    }
}

/// A `SettingsLabel` with its current value, for buttons and links. Colours
/// are set here because a button would otherwise tint its text green.
private struct SettingsRow: View {
    let label: SettingsLabel
    let value: String?
    /// Shows an arrow: the row leaves RunCheck for another app or a website.
    let opensOutside: Bool
    let isWorking: Bool

    init(
        _ title: LocalizedStringKey,
        symbol: String,
        color: Color = Palette.accent,
        value: String? = nil,
        opensOutside: Bool = false,
        isWorking: Bool = false
    ) {
        label = SettingsLabel(title, symbol: symbol, color: color)
        self.value = value
        self.opensOutside = opensOutside
        self.isWorking = isWorking
    }

    var body: some View {
        HStack {
            label
            Spacer()
            if let value {
                Text(value)
                    .foregroundStyle(Color.secondary)
                    .multilineTextAlignment(.trailing)
            }
            if isWorking {
                ProgressView()
            } else if opensOutside {
                Image(systemName: "arrow.up.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(uiColor: .tertiaryLabel))
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Body

/// Weight, used for energy, and step length, used for distance from steps.
private struct BodySettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            Section {
                Toggle("Use weight from Health", isOn: Bindable(model.settings).usesHealthWeight)
                if model.settings.weightIsFromHealth {
                    LabeledContent("Body weight", value: weightLabel(model.settings.weightKilograms))
                } else {
                    Stepper(value: Bindable(model.settings).manualWeightKilograms, in: 30...200, step: 1) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Body weight")
                            Text(weightLabel(model.settings.manualWeightKilograms))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                LabeledContent("Walking step length", value: stepLengthLabel)
            } footer: {
                Text(bodyFooter)
            }
        }
        .navigationTitle("Body")
        .navigationBarTitleDisplayMode(.inline)
        .clearsTabBar()
    }

    private func weightLabel(_ kilograms: Double) -> String {
        Formatters.bodyWeight(kilograms, metric: model.settings.usesMetric)
    }

    private var stepLengthLabel: String {
        Formatters.stepLength(model.settings.walkStrideMeters, metric: model.settings.usesMetric)
    }

    private var bodyFooter: String {
        let settings = model.settings
        let weight: String = if settings.weightIsFromHealth {
            String(localized: "Weight is the latest in Apple Health. Turn this off to enter your own.")
        } else if settings.usesHealthWeight {
            String(localized: "Apple Health has no weight, so RunCheck uses the one above.")
        } else {
            String(localized: "RunCheck uses the weight above for energy.")
        }
        let stride: String = settings.healthStepLengthMeters != nil
            ? String(localized: "Step length is your 30-day average in Apple Health, used for distance from steps.")
            : String(localized: "Apple Health has no step length yet, so RunCheck uses a standard one. iPhone records it as you walk.")
        return weight + " " + stride
    }
}

// MARK: - Speeds

/// The speeds that separate walk, jog and run.
private struct SpeedSettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            Section {
                Stepper(value: Bindable(model.settings).jogMinSpeedKmh, in: 2...10, step: 0.5) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Jog starts at")
                        Text(speedLabel(model.settings.jogMinSpeedKmh))
                            .foregroundStyle(.secondary)
                    }
                }
                Stepper(value: Bindable(model.settings).runMinSpeedKmh, in: 5...16, step: 0.5) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Run starts at")
                        Text(speedLabel(model.settings.runMinSpeedKmh))
                            .foregroundStyle(.secondary)
                    }
                }
            } footer: {
                Text("Walk is under \(speedLabel(model.settings.jogMinSpeedKmh)). Jog is \(speedLabel(model.settings.jogMinSpeedKmh))–\(speedLabel(model.settings.runMinSpeedKmh)). Run is faster than \(speedLabel(model.settings.runMinSpeedKmh)).")
            }
        }
        .navigationTitle("Speeds")
        .navigationBarTitleDisplayMode(.inline)
        .clearsTabBar()
    }

    private func speedLabel(_ kmh: Double) -> String {
        Formatters.speed(kmh, metric: model.settings.usesMetric)
    }
}
