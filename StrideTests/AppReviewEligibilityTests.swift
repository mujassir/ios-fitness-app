import XCTest
@testable import Stride

final class AppReviewEligibilityTests: XCTestCase {
    func testRequiresMoreThanFiveOpenDays() {
        let goals = [false, false, true, true, false, false, false]
        XCTAssertFalse(
            AppReviewEligibility.isEligible(openDayCount: 5, shareCount: 0, goalMetOnDay: goals)
        )
        XCTAssertTrue(
            AppReviewEligibility.isEligible(openDayCount: 6, shareCount: 0, goalMetOnDay: goals)
        )
    }

    func testConsecutiveTwoDailyGoalsIsEnough() {
        let goals = [false, false, false, false, false, true, true]
        XCTAssertTrue(
            AppReviewEligibility.isEligible(openDayCount: 6, shareCount: 0, goalMetOnDay: goals)
        )
    }

    func testFourGoalDaysInPastSevenIsEnough() {
        let goals = [true, false, true, false, true, false, true]
        XCTAssertTrue(
            AppReviewEligibility.isEligible(openDayCount: 6, shareCount: 0, goalMetOnDay: goals)
        )
    }

    func testThreeScatteredGoalDaysIsNotEnoughWithoutShares() {
        let goals = [true, false, true, false, true, false, false]
        XCTAssertFalse(
            AppReviewEligibility.isEligible(openDayCount: 6, shareCount: 0, goalMetOnDay: goals)
        )
    }

    func testMoreThanFiveSharesIsEnoughWithOpenDays() {
        let goals = Array(repeating: false, count: 7)
        XCTAssertFalse(
            AppReviewEligibility.isEligible(openDayCount: 6, shareCount: 5, goalMetOnDay: goals)
        )
        XCTAssertTrue(
            AppReviewEligibility.isEligible(openDayCount: 6, shareCount: 6, goalMetOnDay: goals)
        )
    }

    func testSharesAloneStillNeedOpenDays() {
        let goals = Array(repeating: false, count: 7)
        XCTAssertFalse(
            AppReviewEligibility.isEligible(openDayCount: 3, shareCount: 20, goalMetOnDay: goals)
        )
    }

    func testDoNotAskAgainOnSameVersion() {
        XCTAssertFalse(
            AppReviewEligibility.canAskAgain(
                hasProvidedFeedback: false,
                lastAskedVersion: "1.2.0",
                currentVersion: "1.2.0"
            )
        )
        XCTAssertTrue(
            AppReviewEligibility.canAskAgain(
                hasProvidedFeedback: false,
                lastAskedVersion: "1.2.0",
                currentVersion: "1.3.0"
            )
        )
    }

    func testFeedbackProvidedNeverAsksAgain() {
        XCTAssertFalse(
            AppReviewEligibility.canAskAgain(
                hasProvidedFeedback: true,
                lastAskedVersion: "1.2.0",
                currentVersion: "9.9.9"
            )
        )
    }

    func testLookbackDaysAreOldestFirstAndLengthSeven() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 20))!
        let days = AppReviewEligibility.lookbackDays(endingAt: now, calendar: calendar)
        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(calendar.component(.day, from: days.first!), 24)
        XCTAssertEqual(calendar.component(.day, from: days.last!), 30)
    }

    func testDayKeyUsesLocalCalendarDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let day = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 1))!
        XCTAssertEqual(AppReviewPrompt.dayKey(day, calendar: calendar), "2026-11-30")
    }

    @MainActor
    func testRecordOpenIsOncePerDay() {
        let suite = "AppReviewEligibilityTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let prompt = AppReviewPrompt(defaults: defaults, calendar: calendar, requestReview: {})
        let morning = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 8))!
        let evening = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 21))!
        let next = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 9))!
        prompt.recordOpen(now: morning)
        prompt.recordOpen(now: evening)
        XCTAssertEqual(prompt.openDayCount, 1)
        prompt.recordOpen(now: next)
        XCTAssertEqual(prompt.openDayCount, 2)
    }

    @MainActor
    func testRateLinkShowsAfterThreeDifferentOpenDays() {
        let suite = "AppReviewEligibilityTests.rateLink.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let prompt = AppReviewPrompt(defaults: defaults, calendar: calendar, requestReview: {})
        func open(day: Int, hour: Int) {
            prompt.recordOpen(now: calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!)
        }
        func isShown() -> Bool {
            AppReviewEligibility.showsRateLink(openDayCount: prompt.openDayCount)
        }

        XCTAssertFalse(isShown())
        // Several opens on one day count once.
        for hour in [8, 12, 21] { open(day: 1, hour: hour) }
        XCTAssertFalse(isShown())
        open(day: 2, hour: 9)
        XCTAssertFalse(isShown())
        // The days don't have to be in a row.
        open(day: 20, hour: 9)
        XCTAssertTrue(isShown())

        // Days saved by an earlier launch still count.
        let relaunched = AppReviewPrompt(defaults: defaults, calendar: calendar, requestReview: {})
        XCTAssertTrue(AppReviewEligibility.showsRateLink(openDayCount: relaunched.openDayCount))
    }

    @MainActor
    func testRateLinkOpensTheAppStoreReviewPage() {
        XCTAssertEqual(
            UpdateChecker.writeReviewURL.absoluteString,
            "https://apps.apple.com/app/id6838771772?action=write-review"
        )
    }

    @MainActor
    func testRecordShareIncrements() {
        let suite = "AppReviewEligibilityTests.share.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let prompt = AppReviewPrompt(defaults: defaults, requestReview: {})
        prompt.recordShare()
        prompt.recordShare()
        XCTAssertEqual(prompt.shareCount, 2)
    }

    @MainActor
    func testEligibleRequestsSystemReviewOncePerVersion() {
        let suite = "AppReviewEligibilityTests.request.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var requests = 0
        let calendar = Calendar(identifier: .gregorian)
        let start = calendar.date(from: DateComponents(year: 2026, month: 11, day: 1))!
        let prompt = AppReviewPrompt(
            defaults: defaults,
            calendar: calendar,
            currentVersion: "1.3.0",
            requestReview: { requests += 1 }
        )
        for offset in 0..<AppReviewEligibility.minimumOpenDays {
            prompt.recordOpen(now: calendar.date(byAdding: .day, value: offset, to: start)!)
        }
        for _ in 0..<AppReviewEligibility.minimumShares { prompt.recordShare() }

        let settings = AppSettings()
        let empty: (Date) -> ActivityStatsBreakdown = { day in
            ActivityStatsBreakdown(
                titleDate: day,
                day: HealthDaySummary(date: day, steps: 0, distanceMeters: 0, calories: 0, exerciseSeconds: 0),
                sessions: [],
                byKind: [:],
                isMonth: false,
                monthDays: []
            )
        }
        prompt.considerPrompt(settings: settings, dayBreakdown: empty)
        XCTAssertEqual(requests, 1)
        XCTAssertEqual(prompt.lastAskedVersion, "1.3.0")
        XCTAssertEqual(defaults.string(forKey: "appReview.lastRequestVersion"), "1.3.0")

        // Same version again: no second request.
        prompt.considerPrompt(settings: settings, dayBreakdown: empty)
        XCTAssertEqual(requests, 1)
    }

    @MainActor
    func testNotEligibleDoesNotRequest() {
        let suite = "AppReviewEligibilityTests.noRequest.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var requests = 0
        let prompt = AppReviewPrompt(
            defaults: defaults,
            currentVersion: "1.3.0",
            requestReview: { requests += 1 }
        )
        prompt.considerPrompt(settings: AppSettings()) { day in
            ActivityStatsBreakdown(
                titleDate: day,
                day: HealthDaySummary(date: day, steps: 0, distanceMeters: 0, calories: 0, exerciseSeconds: 0),
                sessions: [],
                byKind: [:],
                isMonth: false,
                monthDays: []
            )
        }
        XCTAssertEqual(requests, 0)
        XCTAssertNil(prompt.lastAskedVersion)
    }
}
