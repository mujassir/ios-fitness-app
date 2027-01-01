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
                    ScreenTitle(String(localized: "You"))
                        .textCase(nil)
                        .padding(.leading, -20)
                }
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
                    Text("Summary and You are always shown. Tap Reorder and drag to change the order of the tab bar, rings and goals. When the tabs don't all fit, swipe the tab bar to see the rest.")
                }
                .environment(\.editMode, .constant(isReorderingTabs ? .active : .inactive))

                Section {
                    CapsuleSegmentedPicker(
                        items: GoalPeriod.allCases,
                        selection: $goalPeriod,
                        title: \.title
                    )
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .accessibilityLabel("Goal period")

                    ForEach(goalTabs) { tab in
                        goalRow(tab)
                    }

                    RaceGoalRow()

                    Toggle("Suggest Higher Goals", isOn: Bindable(model.settings).suggestsGoalIncreases)
                } header: {
                    Text("Goals")
                } footer: {
                    Text("Goals are shown for the tabs turned on above. Daily goals fill the rings in Daily view, weekly goals in Week view, and monthly goals in Month view. With Suggest Higher Goals on, Summary offers a goal about 10% higher once you\u{2019}ve met a daily goal on \(GoalSuggestions.raiseDaysNeeded) of the last \(GoalSuggestions.raiseWindow) days. Running and jogging goals start from your last 30 days.")
                }

                Section {
                    NavigationLink {
                        PersonalBestsView()
                    } label: {
                        Label {
                            Text("Personal bests")
                        } icon: {
                            Image(systemName: "trophy.fill")
                                .foregroundStyle(.yellow)
                        }
                    }
                    NavigationLink {
                        YearInReviewView()
                    } label: {
                        Label {
                            Text("Year in Review")
                        } icon: {
                            Image(systemName: "sparkles")
                                .foregroundStyle(Palette.accent)
                        }
                    }
                } header: {
                    Text("Highlights")
                }

                Section("Appearance") {
                    CapsuleSegmentedPicker(
                        items: AppAppearance.allCases,
                        selection: Bindable(model.settings).appearance,
                        title: \.title
                    )
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .accessibilityLabel("Appearance")
                }

                Section {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        LabeledContent("Language", value: currentLanguageName)
                    }
                    .foregroundStyle(.primary)
                } header: {
                    Text("Language")
                } footer: {
                    Text("Opens RunCheck in iPhone Settings. Tap Language there to pick English or Arabic.")
                }

                Section("Units") {
                    CapsuleSegmentedPicker(
                        items: UnitSystem.allCases,
                        selection: Bindable(model.settings).unitSystem,
                        title: \.title
                    )
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .accessibilityLabel("Distance units")

                }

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
                } header: {
                    Text("Body")
                } footer: {
                    Text(bodyFooter)
                }

                Section {
                    NavigationLink("Advanced") {
                        AdvancedSettingsView()
                    }
                } footer: {
                    Text("How fast you move before RunCheck counts it as a jog or a run.")
                }

                Section("Apple Health") {
                    LabeledContent("Available") {
                        Text(model.health.isAvailable ? "Yes" : "No")
                    }
                    LabeledContent("Access") {
                        Text(model.health.isAuthorized ? "Set up" : "Not set up")
                    }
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
                        HStack {
                            Text(healthButtonTitle)
                            if model.health.isRequesting {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(model.health.isRequesting)
                    if let message = model.health.lastError {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section("About") {
                    LabeledContent("App", value: "RunCheck")
                    LabeledContent("Platform", value: "iPhone")
                    LabeledContent("Version", value: model.updates.currentVersion)
                    if AppReviewEligibility.showsRateLink(openDayCount: model.reviews.openDayCount) {
                        Link("Rate RunCheck", destination: UpdateChecker.writeReviewURL)
                    }
                    NavigationLink("What\u{2019}s New") {
                        WhatsNewHistoryView()
                    }
                    NavigationLink("More from Mujassir") {
                        MoreAppsView()
                    }
                    if let version = model.updates.availableVersion {
                        Button("Update to \(version)") { model.updates.openAppStore() }
                    } else {
                        Button {
                            Task { await model.updates.check(force: true) }
                        } label: {
                            HStack {
                                Text(model.updates.status == .checking ? "Checking\u{2026}" : "Check for Updates")
                                Spacer()
                                switch model.updates.status {
                                case .checking:
                                    ProgressView()
                                case .upToDate:
                                    Text("Up to date")
                                        .foregroundStyle(.secondary)
                                case .failed:
                                    Text("Couldn\u{2019}t check")
                                        .foregroundStyle(.secondary)
                                case .idle:
                                    EmptyView()
                                }
                            }
                        }
                        .disabled(model.updates.status == .checking)
                    }
                    Link("Privacy Policy", destination: URL(string: "https://mujassir.com/runcheck/privacy")!)
                    Link("Support", destination: URL(string: "https://mujassir.com/runcheck/support")!)
                    Text("Shows daily steps plus walk, jog, and run sessions from Apple Health.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("You")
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
            .clearsTabBar()
        }
    }

    private func goalLabel(_ title: String, _ value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            Text(value)
                .font(.title3.bold().monospacedDigit())
                .foregroundStyle(color)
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
                    goalLabel(goalTitle(kind), goalDistance(goal), color: kind.color)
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
                    goalLabel(goalTitle(kind), String(localized: "No goal"), color: .secondary)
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
                    color: SummaryRings.energyColor
                )
            }
        case .sleep:
            Stepper(
                value: Bindable(model.settings).sleepGoalHours,
                in: GoalDefaults.sleepHoursRange,
                step: GoalDefaults.sleepHoursIncrement
            ) {
                VStack(alignment: .leading, spacing: 4) {
                    goalLabel(
                        String(localized: "Sleep per night"),
                        Formatters.sleepDuration(model.settings.sleepGoalHours * 3600),
                        color: Palette.sleep
                    )
                    Text(sleepNeededText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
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
                goalLabel(String(localized: "Steps"), Formatters.steps(model.settings.stepGoal(goalPeriod)), color: SummaryRings.stepsColor)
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

    private var healthButtonTitle: String {
        if model.health.isRequesting { return String(localized: "Waiting for Health…") }
        return model.health.isAuthorized ? String(localized: "Manage access in Health") : String(localized: "Allow Health access")
    }

    private func weightLabel(_ kilograms: Double) -> String {
        if model.settings.usesMetric {
            return String(localized: "\(Int(kilograms.rounded())) kg")
        }
        let pounds = kilograms * 2.20462
        return String(localized: "\(Int(pounds.rounded())) lb")
    }

    private var stepLengthLabel: String {
        let meters = model.settings.walkStrideMeters
        if model.settings.usesMetric {
            return String(localized: "\(Int((meters * 100).rounded())) cm")
        }
        return String(localized: "\(Int((meters / 0.0254).rounded())) in")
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

/// Settings most people never need: the speeds that separate walk, jog and run.
struct AdvancedSettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            Section("Pace") {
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
                Text("Walk is under \(speedLabel(model.settings.jogMinSpeedKmh)). Jog is \(speedLabel(model.settings.jogMinSpeedKmh))–\(speedLabel(model.settings.runMinSpeedKmh)). Run is faster than \(speedLabel(model.settings.runMinSpeedKmh)).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Advanced")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func speedLabel(_ kmh: Double) -> String {
        Formatters.speed(kmh, metric: true)
    }
}
