import Foundation

/// App Group shared by RunCheck and its Home Screen widgets.
enum RunCheckAppGroup {
    static let id = "group.com.mujassir.runcheck"
}

/// Deep links from widgets into RunCheck (`runcheck://tab/<raw>`).
enum RunCheckURL {
    static let scheme = "runcheck"
    static let tabHost = "tab"

    /// Opens Summary when `tabRaw` is nil or `"summary"`.
    static func widgetURL(tabRaw: String?) -> URL {
        let path = tabRaw ?? "summary"
        return URL(string: "\(scheme)://\(tabHost)/\(path)")!
    }

    /// Returns `"summary"` or an `ActivityTab.rawValue`, or nil if the URL is not ours.
    static func parseTabRaw(_ url: URL) -> String? {
        guard url.scheme == scheme else { return nil }
        if url.host == tabHost {
            let raw = url.pathComponents.dropFirst().first ?? url.lastPathComponent
            return raw.isEmpty ? "summary" : raw
        }
        // runcheck://summary
        if let host = url.host, host != tabHost {
            return host
        }
        return "summary"
    }
}

/// One calendar day of progress for a mode (large / medium week strip).
struct WidgetDayProgress: Codable, Equatable, Identifiable, Sendable {
    var dayKey: String
    var weekday: String
    var progress: Double
    var goalMet: Bool

    var id: String { dayKey }
}

/// Daily progress snapshot written by the app and read by the widget extension.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    var updatedAt: Date
    var usesMetric: Bool
    var enabledTabRaws: [String]
    var modes: [WidgetModeProgress]

    static let storageKey = "widgetSnapshot"
}

struct WidgetModeProgress: Codable, Equatable, Identifiable, Sendable {
    var tabRaw: String
    var title: String
    var symbol: String
    /// Full line, e.g. "6,420 of 10,000".
    var valueText: String
    /// Leading figure only, e.g. "6,420".
    var shortValue: String
    var progress: Double
    var colorName: String
    var goalMet: Bool
    /// Rolling last 7 days, oldest → newest.
    var week: [WidgetDayProgress]

    var id: String { tabRaw }

    enum CodingKeys: String, CodingKey {
        case tabRaw, title, symbol, valueText, shortValue, progress, colorName, goalMet, week
    }

    init(
        tabRaw: String,
        title: String,
        symbol: String,
        valueText: String,
        shortValue: String,
        progress: Double,
        colorName: String,
        goalMet: Bool,
        week: [WidgetDayProgress]
    ) {
        self.tabRaw = tabRaw
        self.title = title
        self.symbol = symbol
        self.valueText = valueText
        self.shortValue = shortValue
        self.progress = progress
        self.colorName = colorName
        self.goalMet = goalMet
        self.week = week
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tabRaw = try c.decode(String.self, forKey: .tabRaw)
        title = try c.decode(String.self, forKey: .title)
        symbol = try c.decode(String.self, forKey: .symbol)
        valueText = try c.decode(String.self, forKey: .valueText)
        shortValue = try c.decodeIfPresent(String.self, forKey: .shortValue)
            ?? valueText.split(separator: " of ").first.map(String.init)
            ?? valueText
        progress = try c.decode(Double.self, forKey: .progress)
        colorName = try c.decode(String.self, forKey: .colorName)
        goalMet = try c.decodeIfPresent(Bool.self, forKey: .goalMet) ?? (progress >= 1)
        week = try c.decodeIfPresent([WidgetDayProgress].self, forKey: .week) ?? []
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
    /// Modes to show for a configured focus (`nil` / `"all"` → enabled list).
    func modes(forFocus focusRaw: String?) -> [WidgetModeProgress] {
        let focus = focusRaw ?? "all"
        if focus == "all" {
            return modes
        }
        if let match = modes.first(where: { $0.tabRaw == focus }) {
            return [match]
        }
        // Focused tab is off — fall back to enabled modes.
        return modes
    }

    func primaryMode(forFocus focusRaw: String?) -> WidgetModeProgress? {
        modes(forFocus: focusRaw).first
    }
}
