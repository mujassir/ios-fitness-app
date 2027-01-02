import Foundation

/// App Group shared by RunCheck and its Home Screen widgets.
enum RunCheckAppGroup {
    static let id = "group.com.mujassir.runcheck"
    static let enabledTabsKey = "enabledActivityTabs"
    static let tabOrderKey = "activityTabOrder"
}

/// Deep links from widgets into RunCheck (`runcheck://tab/<raw>`).
enum RunCheckURL {
    static let scheme = "runcheck"
    static let tabHost = "tab"

    static let periodQueryItem = "period"

    /// Opens Summary when `tabRaw` is nil or `"summary"`. `periodRaw` (the
    /// widget's `daily` / `weekly` / `monthly`) opens that period in the app.
    static func widgetURL(tabRaw: String?, periodRaw: String? = nil) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = tabHost
        components.path = "/" + (tabRaw ?? "summary")
        if let periodRaw {
            components.queryItems = [URLQueryItem(name: periodQueryItem, value: periodRaw)]
        }
        return components.url!
    }

    /// The widget period (`daily` / `weekly` / `monthly`) in the URL, if any.
    static func parsePeriodRaw(_ url: URL) -> String? {
        guard url.scheme == scheme else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first { $0.name == periodQueryItem }?
            .value
    }

    /// Returns `"summary"` or an `ActivityTab.rawValue`, or nil if the URL is not ours.
    static func parseTabRaw(_ url: URL) -> String? {
        guard url.scheme == scheme else { return nil }
        if url.host == tabHost {
            let raw = url.pathComponents.dropFirst().first ?? url.lastPathComponent
            return raw.isEmpty ? "summary" : raw
        }
        if let host = url.host, host != tabHost {
            return host
        }
        return "summary"
    }
}

/// Progress against one goal period (daily / weekly / monthly).
struct WidgetPeriodStats: Codable, Equatable, Sendable {
    var valueText: String
    var shortValue: String
    var progress: Double
    var goalMet: Bool

    static let empty = WidgetPeriodStats(
        valueText: "—",
        shortValue: "—",
        progress: 0,
        goalMet: false
    )
}

/// One calendar day of progress for a mode (large / medium week strip).
struct WidgetDayProgress: Codable, Equatable, Identifiable, Sendable {
    var dayKey: String
    var weekday: String
    var progress: Double
    var goalMet: Bool

    var id: String { dayKey }
}

/// Downsampled “by this point” series for medium weekly/monthly graphs.
struct WidgetCompareSeries: Codable, Equatable, Sendable {
    /// Running totals for the current period (oldest → newest).
    var current: [Double]
    /// Running totals for the usual / average period.
    var average: [Double]
    var currentValue: Double
    var averageValue: Double

    var isEmpty: Bool { current.isEmpty && average.isEmpty }

    /// Evenly picks up to `maxPoints` samples from a longer series.
    static func downsample(_ values: [Double], to maxPoints: Int) -> [Double] {
        guard maxPoints > 1, values.count > maxPoints else { return values }
        return (0..<maxPoints).map { index in
            let position = Double(index) / Double(maxPoints - 1) * Double(values.count - 1)
            return values[Int(position.rounded())]
        }
    }

    /// Cumulative current amounts vs a flat daily average ramp.
    static func cumulative(currentAmounts: [Double], averageDaily: Double) -> WidgetCompareSeries {
        var total = 0.0
        let current = currentAmounts.map { total += $0; return total }
        let average = currentAmounts.indices.map { Double($0 + 1) * averageDaily }
        return WidgetCompareSeries(
            current: downsample(current, to: 24),
            average: downsample(average, to: 24),
            currentValue: current.last ?? 0,
            averageValue: average.last ?? 0
        )
    }
}

/// Daily progress snapshot written by the app and read by the widget extension.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    var updatedAt: Date
    var usesMetric: Bool
    var enabledTabRaws: [String]
    var modes: [WidgetModeProgress]
    /// Days in a row at the daily step goal. Nil in snapshots from before
    /// 1.5 and before step history has loaded.
    var stepStreak: WidgetStreak? = nil

    static let storageKey = "widgetSnapshot"

    /// Tabs turned on in the app, from the App Group (widget edit defaults).
    static func appEnabledTabRaws() -> [String] {
        let defaults = UserDefaults(suiteName: RunCheckAppGroup.id)
        let enabled = defaults?.stringArray(forKey: RunCheckAppGroup.enabledTabsKey) ?? []
        if !enabled.isEmpty { return enabled }
        return ["stepper"]
    }

    static func appTabOrderRaws() -> [String] {
        let defaults = UserDefaults(suiteName: RunCheckAppGroup.id)
        let order = defaults?.stringArray(forKey: RunCheckAppGroup.tabOrderKey) ?? []
        let known = ["run", "jog", "walk", "stepper", "energy", "sleep"]
        var result = order.filter(known.contains)
        for raw in known where !result.contains(raw) {
            result.append(raw)
        }
        return result
    }
}

struct WidgetModeProgress: Codable, Equatable, Identifiable, Sendable {
    var tabRaw: String
    var title: String
    var symbol: String
    var colorName: String
    var daily: WidgetPeriodStats
    var weekly: WidgetPeriodStats
    var monthly: WidgetPeriodStats
    /// Rolling last 7 days of *daily* goal progress, oldest → newest.
    var week: [WidgetDayProgress]
    /// Current week vs average of prior weeks (for medium weekly graph).
    var weeklyCompare: WidgetCompareSeries?
    /// Month-to-date vs typical daily pace (for medium monthly graph).
    var monthlyCompare: WidgetCompareSeries?

    var id: String { tabRaw }

    enum CodingKeys: String, CodingKey {
        case tabRaw, title, symbol, colorName, daily, weekly, monthly, week
        case weeklyCompare, monthlyCompare
        // Legacy single-period fields from earlier widget builds.
        case valueText, shortValue, progress, goalMet
    }

    init(
        tabRaw: String,
        title: String,
        symbol: String,
        colorName: String,
        daily: WidgetPeriodStats,
        weekly: WidgetPeriodStats,
        monthly: WidgetPeriodStats,
        week: [WidgetDayProgress],
        weeklyCompare: WidgetCompareSeries? = nil,
        monthlyCompare: WidgetCompareSeries? = nil
    ) {
        self.tabRaw = tabRaw
        self.title = title
        self.symbol = symbol
        self.colorName = colorName
        self.daily = daily
        self.weekly = weekly
        self.monthly = monthly
        self.week = week
        self.weeklyCompare = weeklyCompare
        self.monthlyCompare = monthlyCompare
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tabRaw = try c.decode(String.self, forKey: .tabRaw)
        title = try c.decode(String.self, forKey: .title)
        symbol = try c.decode(String.self, forKey: .symbol)
        colorName = try c.decode(String.self, forKey: .colorName)
        week = try c.decodeIfPresent([WidgetDayProgress].self, forKey: .week) ?? []
        weeklyCompare = try c.decodeIfPresent(WidgetCompareSeries.self, forKey: .weeklyCompare)
        monthlyCompare = try c.decodeIfPresent(WidgetCompareSeries.self, forKey: .monthlyCompare)

        if let daily = try c.decodeIfPresent(WidgetPeriodStats.self, forKey: .daily) {
            self.daily = daily
            weekly = try c.decodeIfPresent(WidgetPeriodStats.self, forKey: .weekly) ?? .empty
            monthly = try c.decodeIfPresent(WidgetPeriodStats.self, forKey: .monthly) ?? .empty
        } else {
            // Older snapshots stored one period on the mode itself.
            let valueText = try c.decodeIfPresent(String.self, forKey: .valueText) ?? "—"
            let shortValue = try c.decodeIfPresent(String.self, forKey: .shortValue)
                ?? valueText.split(separator: " of ").first.map(String.init)
                ?? valueText
            let progress = try c.decodeIfPresent(Double.self, forKey: .progress) ?? 0
            let goalMet = try c.decodeIfPresent(Bool.self, forKey: .goalMet) ?? (progress >= 1)
            let legacy = WidgetPeriodStats(
                valueText: valueText,
                shortValue: shortValue,
                progress: progress,
                goalMet: goalMet
            )
            daily = legacy
            weekly = .empty
            monthly = .empty
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(tabRaw, forKey: .tabRaw)
        try c.encode(title, forKey: .title)
        try c.encode(symbol, forKey: .symbol)
        try c.encode(colorName, forKey: .colorName)
        try c.encode(daily, forKey: .daily)
        try c.encode(weekly, forKey: .weekly)
        try c.encode(monthly, forKey: .monthly)
        try c.encode(week, forKey: .week)
        try c.encodeIfPresent(weeklyCompare, forKey: .weeklyCompare)
        try c.encodeIfPresent(monthlyCompare, forKey: .monthlyCompare)
    }

    func stats(forPeriodRaw raw: String) -> WidgetPeriodStats {
        switch raw {
        case "weekly": weekly
        case "monthly": monthly
        default: daily
        }
    }
}

enum WidgetSnapshotStore {
    static var defaults: UserDefaults? {
        UserDefaults(suiteName: RunCheckAppGroup.id)
    }

    static func save(_ snapshot: WidgetSnapshot) {
        guard let defaults, let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: WidgetSnapshot.storageKey)
    }

    static func load() -> WidgetSnapshot? {
        guard let data = defaults?.data(forKey: WidgetSnapshot.storageKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}

extension WidgetSnapshot {
    /// Modes for the widget checkbox selection, preserving app tab order.
    func modes(selectedTabRaws: [String]) -> [WidgetModeProgress] {
        let selected = Set(selectedTabRaws)
        let ordered = Self.appTabOrderRaws()
        let picked = ordered.compactMap { raw -> WidgetModeProgress? in
            guard selected.contains(raw) else { return nil }
            return modes.first { $0.tabRaw == raw }
        }
        if !picked.isEmpty { return picked }
        // Nothing valid selected — fall back to app-enabled modes in the snapshot.
        let enabled = Set(enabledTabRaws)
        return modes.filter { enabled.contains($0.tabRaw) }
    }
}
