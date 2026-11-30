import Foundation
import StoreKit
import UIKit

/// Decides when to ask for an App Store rating.
///
/// Hard gate: the person has opened RunCheck on more than 5 different days.
/// Then either engagement signal is enough:
/// - any daily target met for 2 consecutive days, or on any 4 of the past 7 days
/// - stats shared more than 5 times
enum AppReviewEligibility {
    /// More than five distinct open days.
    static let minimumOpenDays = 6
    /// More than five shares.
    static let minimumShares = 6
    static let lookbackDays = 7
    static let consecutiveGoalDays = 2
    static let goalDaysInLookback = 4

    /// Pure rules so unit tests can cover every branch without StoreKit.
    static func isEligible(
        openDayCount: Int,
        shareCount: Int,
        goalMetOnDay: [Bool]
    ) -> Bool {
        guard openDayCount >= minimumOpenDays else { return false }
        if shareCount >= minimumShares { return true }
        return meetsGoalPattern(goalMetOnDay)
    }

    /// `goalMetOnDay` is oldest → newest for the lookback window (length 7).
    static func meetsGoalPattern(_ goalMetOnDay: [Bool]) -> Bool {
        guard !goalMetOnDay.isEmpty else { return false }
        let metCount = goalMetOnDay.filter(\.self).count
        if metCount >= goalDaysInLookback { return true }
        if goalMetOnDay.count >= consecutiveGoalDays {
            for index in 0..<(goalMetOnDay.count - 1) {
                if goalMetOnDay[index], goalMetOnDay[index + 1] {
                    return true
                }
            }
        }
        return false
    }

    /// Calendar days in the lookback ending on `now`, oldest first.
    static func lookbackDays(endingAt now: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<lookbackDays).compactMap { offset in
            calendar.date(byAdding: .day, value: -(lookbackDays - 1 - offset), to: today)
        }
    }
}

/// Persists open days and share counts, then asks StoreKit when eligible.
@Observable
@MainActor
final class AppReviewPrompt {
    private enum Key {
        static let openDays = "appReview.openDays"
        static let shareCount = "appReview.shareCount"
        static let lastRequest = "appReview.lastRequest"
        static let lastRequestVersion = "appReview.lastRequestVersion"
    }

    /// At most one system prompt per version from our side; Apple still rate-limits.
    private let minimumDaysBetweenRequests: TimeInterval = 60 * 60 * 24 * 120

    private let defaults: UserDefaults
    private let calendar: Calendar
    private let requestReview: (UIWindowScene) -> Void

    private(set) var openDays: Set<String>
    private(set) var shareCount: Int

    var openDayCount: Int { openDays.count }

    init(
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current,
        requestReview: @escaping (UIWindowScene) -> Void = { scene in
            AppStore.requestReview(in: scene)
        }
    ) {
        self.defaults = defaults
        self.calendar = calendar
        self.requestReview = requestReview
        openDays = Set(defaults.stringArray(forKey: Key.openDays) ?? [])
        shareCount = defaults.integer(forKey: Key.shareCount)
    }

    /// Call when the app becomes active after onboarding.
    func recordOpen(now: Date = .now) {
        let key = Self.dayKey(now, calendar: calendar)
        guard !openDays.contains(key) else { return }
        openDays.insert(key)
        defaults.set(Array(openDays).sorted(), forKey: Key.openDays)
    }

    /// Call when the person taps Share on a stats card.
    func recordShare() {
        shareCount += 1
        defaults.set(shareCount, forKey: Key.shareCount)
    }

    /// Evaluates health for the past 7 days and asks for a review when eligible.
    func considerPrompt(
        settings: AppSettings,
        dayBreakdown: (Date) -> ActivityStatsBreakdown,
        now: Date = .now
    ) {
        guard canRequestAgain(now: now) else { return }
        let days = AppReviewEligibility.lookbackDays(endingAt: now, calendar: calendar)
        let goalFlags = days.map { day in
            Self.metAnyDailyTarget(
                breakdown: dayBreakdown(day),
                settings: settings
            )
        }
        guard AppReviewEligibility.isEligible(
            openDayCount: openDayCount,
            shareCount: shareCount,
            goalMetOnDay: goalFlags
        ) else { return }
        presentReviewPrompt(now: now)
    }

    static func metAnyDailyTarget(
        breakdown: ActivityStatsBreakdown,
        settings: AppSettings
    ) -> Bool {
        for tab in SummaryRings.shownTabs(settings) {
            let ring = SummaryRings.ring(
                for: tab,
                settings: settings,
                breakdown: breakdown,
                goalPeriod: .daily
            )
            if ring.progress >= 1 { return true }
        }
        return false
    }

    private func canRequestAgain(now: Date) -> Bool {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        if defaults.string(forKey: Key.lastRequestVersion) == version {
            return false
        }
        if let last = defaults.object(forKey: Key.lastRequest) as? Date,
           now.timeIntervalSince(last) < minimumDaysBetweenRequests {
            return false
        }
        return true
    }

    private func presentReviewPrompt(now: Date) {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
            return
        }
        requestReview(scene)
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        defaults.set(now, forKey: Key.lastRequest)
        defaults.set(version, forKey: Key.lastRequestVersion)
    }

    nonisolated static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: calendar.startOfDay(for: date))
    }
}
