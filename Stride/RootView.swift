import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var showsAccessPrompt = false
    @State private var accessPromptDismissed = false
    @State private var wasInBackground = false
    @State private var showsWhatsNew = false

    var body: some View {
        @Bindable var updates = model.updates
        Group {
            if !model.settings.hasCompletedOnboarding {
                OnboardingView()
            } else if !model.settings.hasChosenPreferredTabs {
                ModePickerView()
            } else {
                MainTabView()
                    .tint(Palette.accent)
                    .alert("No Health data", isPresented: held($showsAccessPrompt)) {
                        Button("Open Health") { model.health.openHealthApp() }
                        Button("Try Again") {
                            Task { await checkHealthAccess(requestIfNeeded: true) }
                        }
                        Button("Not Now", role: .cancel) { accessPromptDismissed = true }
                    } message: {
                        Text("RunCheck can't read any steps or workouts. In Health, tap your profile, then Apps → RunCheck, and turn on all categories.")
                    }
                    .neutralAlertTint()
            }
        }
        .tint(Color.accentColor)
        .onOpenURL { model.handleOpenURL($0) }
        .onChange(of: model.health.todaySteps) { _, _ in
            guard model.settings.hasChosenPreferredTabs else { return }
            model.publishWidgetSnapshot()
        }
        .onChange(of: model.health.sleepNights) { _, _ in
            // New sleep from Health: last night's widget figure changes.
            guard model.settings.hasChosenPreferredTabs else { return }
            model.publishWidgetSnapshot()
        }
        .onChange(of: model.health.preparedVersion) { _, _ in
            guard model.settings.hasChosenPreferredTabs else { return }
            model.publishWidgetSnapshot()
        }
        .task {
            // What's New first, once per updated version. Onboarding already
            // finished at launch means an earlier RunCheck was used here; a
            // first launch never sees it on top of onboarding.
            let onboarded = model.settings.hasCompletedOnboarding
                && model.settings.hasChosenPreferredTabs
            if !onboarded {
                WhatsNew.markSeen()
            } else if WhatsNew.shouldShow(existingUser: true) {
                // The Health sheet would block it, so start up once it's closed.
                showsWhatsNew = true
                return
            }
            await startUp()
        }
        .onChange(of: scenePhase) { _, phase in
            // Coming back from the Health app (or the background): reload, so
            // access turned on there shows up straight away.
            if phase == .background { wasInBackground = true }
            guard phase == .active,
                  !showsWhatsNew,
                  model.settings.hasCompletedOnboarding,
                  model.settings.hasChosenPreferredTabs else { return }
            model.noteAppBecameActive()
            guard wasInBackground else { return }
            wasInBackground = false
            Task {
                await checkHealthAccess(requestIfNeeded: false)
                await model.updates.check()
                model.publishWidgetSnapshot()
            }
        }
        .sheet(isPresented: $showsWhatsNew, onDismiss: {
            WhatsNew.markSeen()
            Task { await startUp() }
        }) {
            WhatsNewView(
                features: WhatsNew.currentFeatures,
                footnote: WhatsNew.currentFootnote
            ) {
                showsWhatsNew = false
            }
        }
        // The update alert waits until What's New is closed.
        .tint(Palette.accent)
        .alert("Update available", isPresented: held($updates.showsPrompt)) {
            Button("Update") { model.updates.openAppStore() }
            Button("Not Now", role: .cancel) { model.updates.skipAvailableVersion() }
        } message: {
            if let version = model.updates.availableVersion {
                Text("RunCheck \(version) is on the App Store. You have \(model.updates.currentVersion).")
            }
        }
        .neutralAlertTint()
    }

    /// Launch work once onboarding is done: Health access, update check, observers.
    private func startUp() async {
        guard model.settings.hasCompletedOnboarding,
              model.settings.hasChosenPreferredTabs else { return }
        model.noteAppBecameActive()
        // Tops up a long plan's reminders and picks up a language change.
        RaceReminders.sync(model.settings.raceGoal, metric: model.settings.usesMetric)
        await checkHealthAccess(requestIfNeeded: true)
        await model.updates.check()
        await model.health.startObserving()
    }

    /// An alert binding that stays false while the What's New sheet is up.
    private func held(_ binding: Binding<Bool>) -> Binding<Bool> {
        Binding(
            get: { binding.wrappedValue && !showsWhatsNew },
            set: { binding.wrappedValue = $0 }
        )
    }

    /// Re-shows the Health sheet for unanswered types, reloads stats, and
    /// prompts when Health still returns nothing.
    private func checkHealthAccess(requestIfNeeded: Bool) async {
        if requestIfNeeded {
            await model.health.requestAuthorizationIfNeeded()
        } else {
            model.health.refreshAuthorizationStatus()
        }
        await model.refresh()
        if model.health.accessLikelyMissing {
            if !accessPromptDismissed { showsAccessPrompt = true }
        } else {
            showsAccessPrompt = false
            accessPromptDismissed = false
        }
    }
}

struct MainTabView: View {
    @Environment(AppModel.self) private var model
    @State private var selection: AppTab = .summary

    private var tabs: [AppTab] {
        [.summary]
            + model.settings.orderedEnabledTabs.map(AppTab.activity)
            + [.settings]
    }

    var body: some View {
        ZStack {
            // Only the visible tab is built. Period and selected day live in
            // AppModel, so they carry over when switching tabs.
            screen(for: selection)
                .id(selection)
        }
        .overlay(alignment: .bottom) {
            // Floats over the content. Scrolling screens add their own bottom
            // margin (clearsTabBar) so their last card ends above it.
            ScrollingTabBar(tabs: tabs, selection: $selection)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            // Screens hide the navigation bar, so fill the status bar area
            // to keep scrolled content from showing behind the clock. A
            // colour background extends into the safe area on its own.
            Color.clear
                .frame(height: 0)
                .background(Color(.systemGroupedBackground))
        }
        .task(id: StatsSettingsKey(
            detection: model.settings.detection,
            weight: model.settings.weightKilograms
        )) {
            // Settings changed (or first appearance): wait for stepper taps to
            // settle, then recalculate Week and Month in the background.
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await model.prewarm()
        }
        .onChange(of: tabs) { _, newTabs in
            if !newTabs.contains(selection) {
                selection = .settings
            }
        }
        .onAppear { applyPendingOpenTab() }
        .onChange(of: model.pendingOpenTabRaw) { _, _ in
            applyPendingOpenTab()
        }
    }

    private func applyPendingOpenTab() {
        guard let raw = model.pendingOpenTabRaw else { return }
        model.pendingOpenTabRaw = nil
        if raw == "summary" {
            selection = .summary
            return
        }
        if let tab = ActivityTab(rawValue: raw) {
            selection = tabs.contains(.activity(tab)) ? .activity(tab) : .summary
        }
    }

    @ViewBuilder
    private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .summary: StatsView(focus: .summary)
        case .activity(.race): RaceTabView()
        case .activity(let activity): StatsView(focus: activity.focus)
        case .settings: SettingsView()
        }
    }
}

private struct StatsSettingsKey: Hashable {
    let detection: ActivityDetectionSettings
    let weight: Double
}

enum AppTab: Hashable, Identifiable {
    case summary
    case activity(ActivityTab)
    case settings

    var id: String {
        switch self {
        case .summary: "summary"
        case .activity(let tab): tab.rawValue
        case .settings: "settings"
        }
    }

    var title: String {
        switch self {
        case .summary: String(localized: "Summary")
        case .activity(let tab): tab.title
        case .settings: String(localized: "Settings")
        }
    }

    var symbol: String {
        switch self {
        case .summary: "chart.bar.fill"
        case .activity(let tab): tab.symbol
        case .settings: "gearshape.fill"
        }
    }

    var color: Color {
        switch self {
        case .activity(let tab): tab.color
        case .summary: .accentColor
        // Settings isn't an activity, so its gear stays grey.
        case .settings: .primary.opacity(0.7)
        }
    }
}

/// How the tab bar divides its width. All tabs share it while each gets at
/// least `minItemWidth`. Past that, the last tab (Settings) stays pinned at the
/// end and the others scroll beside it.
struct TabBarLayout: Equatable {
    /// Tabs on screen beside the pinned one when the bar scrolls; the
    /// fraction peeks in at the edge to show there are more.
    static let visibleWhenScrolling: CGFloat = 3.7

    let scrolls: Bool
    let itemWidth: CGFloat

    /// - Parameter width: room for the tabs, without the bar's own padding.
    init(width: CGFloat, tabCount: Int, minItemWidth: CGFloat, pinnedWidth: CGFloat) {
        let evenWidth = width / CGFloat(max(tabCount, 1))
        scrolls = evenWidth < minItemWidth
        itemWidth = scrolls
            ? max(minItemWidth, (width - pinnedWidth) / Self.visibleWhenScrolling)
            : evenWidth
    }
}

/// A floating tab bar in the style of the system one. See `TabBarLayout` for
/// what happens when the tabs don't all fit.
struct ScrollingTabBar: View {
    let tabs: [AppTab]
    @Binding var selection: AppTab

    /// Narrowest a tab (and its highlight) may get before the bar scrolls.
    /// Five fit on every iPhone at the standard text size; larger text needs
    /// more room, so the bar scrolls sooner.
    @ScaledMetric(relativeTo: .caption) private var minItemWidth: CGFloat = 64
    private let pinnedWidth: CGFloat = 72
    private let barHeight = CapsuleBarMetrics.height
    private let inset = CapsuleBarMetrics.inset
    private let gap = CapsuleBarMetrics.itemGap

    init(tabs: [AppTab], selection: Binding<AppTab>) {
        self.tabs = tabs
        _selection = selection
    }

    var body: some View {
        GeometryReader { proxy in
            let edge = inset - gap / 2
            let layout = TabBarLayout(
                width: proxy.size.width - edge * 2,
                tabCount: tabs.count,
                minItemWidth: minItemWidth,
                pinnedWidth: pinnedWidth
            )
            let pinned = layout.scrolls ? tabs.last : nil

            HStack(spacing: 0) {
                ScrollViewReader { reader in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 0) {
                            ForEach(tabs.filter { $0 != pinned }) { tab in
                                item(tab, width: layout.itemWidth)
                                    .id(tab)
                            }
                        }
                        .padding(.horizontal, edge)
                        .frame(height: barHeight)
                    }
                    .frame(height: barHeight)
                    .scrollDisabled(!layout.scrolls)
                    .scrollClipDisabled(false)
                    .onChange(of: selection) { _, tab in
                        guard layout.scrolls, tab != pinned else { return }
                        withAnimation(.snappy) { reader.scrollTo(tab, anchor: .center) }
                    }
                }

                if let pinned {
                    Divider()
                        .frame(height: 36)
                    item(pinned, width: pinnedWidth)
                        .padding(.trailing, edge)
                }
            }
        }
        .frame(height: barHeight)
        .background(CapsuleBarBackground())
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func item(_ tab: AppTab, width: CGFloat) -> some View {
        let isSelected = tab == selection
        return Button {
            withAnimation(.snappy) { selection = tab }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(height: 24)
                    .foregroundStyle(tab.color)
                Text(tab.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .foregroundStyle(Color.primary)
            }
            .frame(width: width - gap, height: CapsuleBarMetrics.highlightHeight)
            .background {
                if isSelected {
                    CapsuleHighlight()
                }
            }
            .frame(width: width)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }
}
