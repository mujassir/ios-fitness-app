import Foundation

/// Temporary developer toggles. Remove or flip off before App Store release.
enum DebugFlags {
    /// UserDefaults key — set to `false` to force current-period-only even in Debug.
    static let celebratePastPeriodsKey = "debugCelebratePastPeriods"

    /// TEMPORARY: when true, goal celebrations also fire on past day/week/month views.
    /// Defaults ON in Debug builds, OFF in Release. Production path remains current-period-only when this is false.
    static var debugCelebratePastPeriods: Bool {
        #if DEBUG
        if UserDefaults.standard.object(forKey: celebratePastPeriodsKey) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: celebratePastPeriodsKey)
        #else
        return false
        #endif
    }
}
