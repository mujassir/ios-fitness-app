import XCTest
@testable import Stride

final class SleepWidgetTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        return calendar
    }

    /// Noon on Wednesday 11 March 2026 in Riyadh.
    private var today: Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 11, hour: 12))!
    }

    private func day(_ offset: Int) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset, to: today)!)
    }

    /// Hours asleep by night, keyed by days before today (0 is last night).
    private func nights(_ hours: [Int: Double]) -> [Date: SleepNight] {
        var result: [Date: SleepNight] = [:]
        for (offset, value) in hours {
            let morning = day(-offset)
            let start = morning.addingTimeInterval(-60 * 60)
            result[morning] = SleepNight(date: morning, segments: [
                SleepSegment(start: start, end: start.addingTimeInterval(value * 3600), stage: .core)
            ])
        }
        return result
    }

    private func mode(_ hours: [Int: Double], goal: Double = 8) -> WidgetModeProgress {
        SleepWidget.mode(
            nights: nights(hours),
            goalHours: goal,
            today: today,
            weekStart: day(-3),   // Sunday 8 March
            monthStart: day(-10), // 1 March
            weekDays: (0..<7).map { day($0 - 6) },
            title: "Sleep",
            symbol: "bed.double.fill",
            weekdayLabel: { _ in "S" },
            dayKey: { "\($0.timeIntervalSince1970)" },
            calendar: calendar
        )
    }

    func testDailyIsLastNightAgainstGoal() {
        let result = mode([0: 6, 1: 9])
        XCTAssertEqual(result.tabRaw, "sleep")
        XCTAssertEqual(result.colorName, "sleep")
        XCTAssertEqual(result.daily.progress, 0.75, accuracy: 0.001)
        XCTAssertFalse(result.daily.goalMet)
        XCTAssertEqual(result.daily.shortValue, Formatters.sleepDuration(6 * 3600))
    }

    func testMissingLastNightShowsDash() {
        let result = mode([1: 8])
        XCTAssertEqual(result.daily.shortValue, "—")
        XCTAssertEqual(result.daily.progress, 0)
        XCTAssertFalse(result.daily.goalMet)
    }

    func testWeeklyAndMonthlyAverageTheNightsInPeriod() {
        // This week: 0, 1, 2, 3 nights ago. Earlier this month: 5 nights ago.
        let result = mode([0: 8, 1: 6, 2: 7, 3: 7, 5: 2, 12: 1])
        XCTAssertEqual(result.weekly.progress, 7.0 / 8, accuracy: 0.001)
        XCTAssertEqual(result.monthly.progress, 6.0 / 8, accuracy: 0.001)
        XCTAssertEqual(result.weekly.shortValue, Formatters.sleepDuration(7 * 3600))
    }

    func testGoalMetWithinAMinute() {
        let result = mode([0: 8 - 0.5 / 60])
        XCTAssertTrue(result.daily.goalMet)
    }

    func testWeekStripShowsLastSevenNights() {
        let result = mode([0: 8, 6: 4])
        XCTAssertEqual(result.week.count, 7)
        XCTAssertEqual(result.week.first?.progress ?? 0, 0.5, accuracy: 0.001)
        XCTAssertTrue(result.week.last?.goalMet ?? false)
        XCTAssertEqual(result.week[3].progress, 0)
        XCTAssertFalse(result.week[3].goalMet)
    }

    func testSleepIsAKnownWidgetTab() {
        XCTAssertTrue(WidgetSnapshot.appTabOrderRaws().contains("sleep"))
    }
}
