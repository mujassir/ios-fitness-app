import SwiftUI

/// A one-time "What's New" sheet shown the first time an updated RunCheck opens.
/// New installs never see it; it only appears for versions listed in `releases`.
enum WhatsNew {
    struct Feature: Identifiable {
        var id: String { title }
        var symbol: String
        var title: String
        var detail: String
    }

    /// Features to show per version. A version with no entry shows nothing.
    static let releases: [String: [Feature]] = [
        "1.6.2": [
            Feature(
                symbol: "gearshape.fill",
                title: String(localized: "You is now Settings"),
                detail: String(localized: "Tabs, goals, highlights and preferences are easier to find, all on one screen.")
            ),
            Feature(
                symbol: "dock.rectangle",
                title: String(localized: "A better tab bar"),
                detail: String(localized: "Up to five tabs fit side by side. With more, Settings always stays at the end.")
            ),
            Feature(
                symbol: "paintpalette.fill",
                title: String(localized: "Clearer colours"),
                detail: String(localized: "A deeper green in light mode makes buttons and text easier to read.")
            )
        ],
        "1.6.1": [
            Feature(
                symbol: "calendar.badge.checkmark",
                title: String(localized: "Race training plan"),
                detail: String(localized: "A target for each week up to race day, with a preparation guide and reminders. In Saudi Arabia, set up the Riyadh Marathon from Summary.")
            ),
            Feature(
                symbol: "flag.checkered",
                title: String(localized: "New Race tab"),
                detail: String(localized: "See how your past races went, with splits and tips for the next one. Turn it on in Settings \u{2192} Tabs.")
            )
        ],
        "1.6.0": [
            Feature(
                symbol: "flag.checkered",
                title: String(localized: "Race goal"),
                detail: String(localized: "Turn on Race in Settings \u{2192} Tabs, then add your race in Goals. The Running tab counts down the days and shows your goal time and pace.")
            ),
            Feature(
                symbol: "stopwatch.fill",
                title: String(localized: "Race times"),
                detail: String(localized: "Personal bests now include your fastest half marathon and marathon, with estimated race times from your last 8 weeks.")
            ),
            Feature(
                symbol: "chart.bar.fill",
                title: String(localized: "Running each week"),
                detail: String(localized: "The Running tab\u{2019}s Week view shows your running each week and your long run, against your weekly goal.")
            ),
            Feature(
                symbol: "switch.2",
                title: String(localized: "Control Center"),
                detail: String(localized: "Add RunCheck to Control Center or the Action button to see today\u{2019}s steps or open a tab.")
            )
        ],
        "1.5.5": [
            Feature(
                symbol: "trophy.fill",
                title: String(localized: "Personal bests"),
                detail: String(localized: "Your fastest km, 5 km and 10 km, longest run, jog and walk, and best step days and weeks. Sessions that set a record get a trophy.")
            ),
            Feature(
                symbol: "sparkles",
                title: String(localized: "Year in Review"),
                detail: String(localized: "Your year in steps, distance, sessions, best month, streaks and sleep. Share it as a card, or look back at last year.")
            ),
            Feature(
                symbol: "link",
                title: String(localized: "Sleep and activity"),
                detail: String(localized: "The Sleep tab shows how your sleep links to your steps and run speed over the last 90 days.")
            )
        ],
        "1.5.1": [
            Feature(
                symbol: "moon.zzz.fill",
                title: String(localized: "Sleep needed tonight"),
                detail: String(localized: "Your sleep goal, plus a little more after an active day and half your sleep debt. See it in Sleep and in Settings \u{2192} Goals.")
            ),
            Feature(
                symbol: "bed.double.fill",
                title: String(localized: "More accurate nights"),
                detail: String(localized: "Naps are kept apart from your main sleep, one source is used when two record the same night, and new cards show naps, restorative sleep and sleep debt.")
            ),
            Feature(
                symbol: "flame.fill",
                title: String(localized: "Sleep streaks and widgets"),
                detail: String(localized: "See the nights in a row you reach your sleep goal, and add a Sleep widget with last night or your average night.")
            )
        ],
        "1.5.0": [
            Feature(
                symbol: "waveform",
                title: String(localized: "Ask Siri"),
                detail: String(localized: "Ask Siri for your steps, distance, energy or goal progress, or use them in Shortcuts. Try \u{201C}How many steps have I taken in RunCheck\u{201D}.")
            ),
            Feature(
                symbol: "flame.fill",
                title: String(localized: "Step streaks"),
                detail: String(localized: "Summary counts the days in a row you reach your step goal, and your best streak. Widgets can show it too.")
            ),
            Feature(
                symbol: "figure.walk",
                title: String(localized: "Your step length and weight"),
                detail: String(localized: "Distance from steps now uses your step length from Apple Health, and energy uses your latest weight. Change it in Settings \u{2192} Body.")
            )
        ],
        "1.4.1": [
            Feature(
                symbol: "bed.double.fill",
                title: String(localized: "New Sleep tab"),
                detail: String(localized: "See each night\u{2019}s sleep stages, bedtime, wake-up and time awake. Turn it on in Settings \u{2192} Tabs.")
            ),
            Feature(
                symbol: "chart.bar.fill",
                title: String(localized: "Sleep by week and month"),
                detail: String(localized: "Week and Month chart your time asleep each night, with your average bedtime, wake-up and how steady your schedule is.")
            ),
            Feature(
                symbol: "target",
                title: String(localized: "A sleep goal"),
                detail: String(localized: "Set the hours you want each night in Settings \u{2192} Goals, and see how many nights you reached it.")
            )
        ],
        "1.4.0": [
            Feature(
                symbol: "globe",
                title: String(localized: "RunCheck in Arabic"),
                detail: String(localized: "The whole app now reads in Arabic, right to left, with numbers in your iPhone\u{2019}s format. To switch, go to Settings \u{2192} Language.")
            ),
            Feature(
                symbol: "target",
                title: String(localized: "Easier goals to start"),
                detail: String(localized: "New goals start at 4,000 steps a day, with walk and energy goals to match. Running and jogging goals start from your last 30 days when you set them.")
            ),
            Feature(
                symbol: "arrow.up.forward.circle",
                title: String(localized: "Suggest higher goals"),
                detail: String(localized: "Turn it on in Settings \u{2192} Goals. Once you meet a daily goal on most days, RunCheck offers one about 10% higher.")
            ),
            Feature(
                symbol: "gearshape",
                title: String(localized: "Simpler settings"),
                detail: String(localized: "Pace settings moved to Settings \u{2192} Walk, jog and run speeds, and Check for Updates now tells you when you\u{2019}re up to date.")
            )
        ],
        "1.3.0": [
            Feature(
                symbol: "apps.iphone",
                title: String(localized: "Smarter widgets"),
                detail: String(localized: "Pick Daily, Weekly or Monthly and the modes to show. Tap a widget to open RunCheck on that period.")
            ),
            Feature(
                symbol: "circle.circle",
                title: String(localized: "Rings at a glance"),
                detail: String(localized: "Small and medium widgets show a ring for each mode, with today\u{2019}s, this week\u{2019}s or this month\u{2019}s progress.")
            ),
            Feature(
                symbol: "calendar",
                title: String(localized: "Look back by month"),
                detail: String(localized: "Month shows buttons for this month and the three before it, and the rings list just your totals.")
            )
        ]
    ]

    /// Shown under the features, so people know where the new things live.
    static let footnote: [String: String] = [
        "1.6.2": String(localized: "To see Race in Goals, turn on Race in Settings \u{2192} Tabs."),
        "1.6.0": String(localized: "Turn on Race in Settings \u{2192} Tabs, then add your race in Goals. To add a RunCheck control, open Control Center, tap +, then Add a Control."),
        "1.5.5": String(localized: "Find Personal bests and Year in Review in Settings \u{2192} Highlights. In December and January, Summary shows your year too. With the Hijri calendar, it also shows your Hijri year as it ends."),
        "1.5.0": String(localized: "To show your streak on a widget, touch and hold the widget, tap Edit Widget, and turn on Step Streak."),
        "1.4.1": String(localized: "Sleep comes from Apple Health: an Apple Watch worn to bed, the iPhone Sleep Focus schedule, or another sleep app."),
        String(localized: "1.3.0"): String(localized: "To add one, touch and hold the Home Screen, tap Edit, then Add Widget, and choose RunCheck.")
    ]

    static let lastSeenKey = "whatsNew.lastSeenVersion"

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    static var currentFeatures: [Feature] { releases[currentVersion] ?? [] }

    /// Every version with features, newest first, for Settings \u{2192} What's New.
    static var versions: [String] {
        releases.keys.sorted { $0.compare($1, options: .numeric) == .orderedDescending }
    }
    static var currentFootnote: String? { footnote[currentVersion] }

    /// Decides once per launch whether to show the sheet.
    /// - Parameters:
    ///   - existingUser: true when an earlier RunCheck was used on this device
    ///     (versions before 1.3 never saved a "last seen" version, so we pass
    ///     whether onboarding was already finished when the app launched).
    ///   - version: the running version; defaults to the bundle's.
    static func shouldShow(
        existingUser: Bool,
        version: String = currentVersion,
        defaults: UserDefaults = .standard
    ) -> Bool {
        let lastSeen = defaults.string(forKey: lastSeenKey)
        guard lastSeen != version else { return false }

        let isUpdate = lastSeen != nil || existingUser
        guard isUpdate, !(releases[version] ?? []).isEmpty else {
            // New install, or nothing to announce: remember this version quietly.
            defaults.set(version, forKey: lastSeenKey)
            return false
        }
        return true
    }

    static func markSeen(version: String = currentVersion, defaults: UserDefaults = .standard) {
        defaults.set(version, forKey: lastSeenKey)
    }
}

struct WhatsNewView: View {
    var features: [WhatsNew.Feature]
    var footnote: String?
    var onContinue: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(spacing: 8) {
                        Text("What\u{2019}s New in RunCheck")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                        Text("Version \(WhatsNew.currentVersion)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 48)

                    ForEach(features) { feature in
                        HStack(alignment: .top, spacing: 16) {
                            Image(systemName: feature.symbol)
                                .font(.title)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 44)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(feature.title)
                                    .font(.headline)
                                Text(feature.detail)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }

                    if let footnote {
                        Text(footnote)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 32)
            }

            Button(action: onContinue) {
                Text("Continue")
                    .font(.headline)
                    .foregroundStyle(Palette.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 32)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: 560)
        .interactiveDismissDisabled()
    }
}

/// Every release's new features, newest first. Opened from Settings.
struct WhatsNewHistoryView: View {
    var body: some View {
        List {
            ForEach(WhatsNew.versions, id: \.self) { version in
                Section {
                    ForEach(WhatsNew.releases[version] ?? []) { feature in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: feature.symbol)
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 32)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(feature.title)
                                    .font(.headline)
                                Text(feature.detail)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text(version == WhatsNew.currentVersion
                         ? String(localized: "Version \(version) (this version)")
                         : String(localized: "Version \(version)"))
                } footer: {
                    if let footnote = WhatsNew.footnote[version] {
                        Text(footnote)
                    }
                }
            }
        }
        .navigationTitle(String(localized: "What\u{2019}s New"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .clearsTabBar()
    }
}

#Preview {
    WhatsNewView(
        features: WhatsNew.releases["1.3.0"] ?? [],
        footnote: WhatsNew.footnote["1.3.0"]
    ) {}
}
