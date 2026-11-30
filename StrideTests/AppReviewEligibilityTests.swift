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
        let prompt = AppReviewPrompt(defaults: defaults, calendar: calendar) { _ in }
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
    func testRecordShareIncrements() {
        let suite = "AppReviewEligibilityTests.share.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let prompt = AppReviewPrompt(defaults: defaults) { _ in }
        prompt.recordShare()
        prompt.recordShare()
        XCTAssertEqual(prompt.shareCount, 2)
    }
}
