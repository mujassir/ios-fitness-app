import Foundation

/// App Group shared by RunCheck and its Home Screen widgets.
enum RunCheckAppGroup {
    static let id = "group.com.mujassir.runcheck"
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
    var valueText: String
    var progress: Double
    var colorName: String

    var id: String { tabRaw }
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
