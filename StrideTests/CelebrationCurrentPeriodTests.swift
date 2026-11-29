import XCTest
@testable import Stride

final class CelebrationCurrentPeriodTests: XCTestCase {
    private var calendar: Calendar {
        StatsPeriod.sundayCalendar
    }

    func testDailyCurrentTodayOnly() {
        let today = calendar.startOfDay(for: .now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        XCTAssertTrue(
            StatsPeriod.isViewingCurrentPeriod(
                .daily,
                selectedDay: today,
                selectedWeekStart: StatsPeriod.startOfWeek(containing: today),
                monthOffset: 0,
                calendar: calendar
            )
        )
        XCTAssertFalse(
            StatsPeriod.isViewingCurrentPeriod(
                .daily,
                selectedDay: yesterday,
                selectedWeekStart: StatsPeriod.startOfWeek(containing: today),
                monthOffset: 0,
                calendar: calendar
            )
        )
    }

    func testWeekCurrentThisWeekOnly() {
        let thisWeek = StatsPeriod.startOfWeek(containing: .now)
        let lastWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: thisWeek)!
        XCTAssertTrue(
            StatsPeriod.isViewingCurrentPeriod(
                .week,
                selectedDay: .now,
                selectedWeekStart: thisWeek,
                monthOffset: 0,
                calendar: calendar
            )
        )
        XCTAssertFalse(
            StatsPeriod.isViewingCurrentPeriod(
                .week,
                selectedDay: .now,
                selectedWeekStart: lastWeek,
                monthOffset: 0,
                calendar: calendar
            )
        )
    }

    func testMonthCurrentOffsetZeroOnly() {
        XCTAssertTrue(
            StatsPeriod.isViewingCurrentPeriod(
                .month,
                selectedDay: .now,
                selectedWeekStart: StatsPeriod.startOfWeek(containing: .now),
                monthOffset: 0,
                calendar: calendar
            )
        )
        XCTAssertFalse(
            StatsPeriod.isViewingCurrentPeriod(
                .month,
                selectedDay: .now,
                selectedWeekStart: StatsPeriod.startOfWeek(containing: .now),
                monthOffset: -1,
                calendar: calendar
            )
        )
    }
}
