import XCTest
@testable import Stride

final class SleepStreakTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        return calendar
    }

    /// Noon on 10 March 2026 in Riyadh.
    private var today: Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 12))!
    }

    /// Hours asleep by night, oldest first, ending last night. nil is a
    /// night with nothing recorded.
    private func nights(_ hours: [Double?]) -> [Date: SleepNight] {
        var result: [Date: SleepNight] = [:]
        for (index, value) in hours.enumerated() {
            guard let value else { continue }
            let offset = index - (hours.count - 1)
            let day = calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset, to: today)!)
            let start = day.addingTimeInterval(-60 * 60) // 11 pm the night before
            result[day] = SleepNight(date: day, segments: [
                SleepSegment(start: start, end: start.addingTimeInterval(value * 3600), stage: .core)
            ])
        }
        return result
    }

    private func streak(_ hours: [Double?], goal: Double = 8) -> SleepStreak {
        SleepStreak.compute(nights: nights(hours), goalHours: goal, today: today, calendar: calendar)
    }

    func testCountsNightsInARowUpToLastNight() {
        let result = streak([6, 8, 8.5, 8])
        XCTAssertEqual(result.current, 3)
        XCTAssertEqual(result.best, 3)
        XCTAssertEqual(result.lastNight, .met)
    }

    func testShortLastNightBreaksTheStreak() {
        let result = streak([8, 8, 8, 7])
        XCTAssertEqual(result.current, 0)
        XCTAssertEqual(result.best, 3)
        XCTAssertEqual(result.lastNight, .missed)
    }

    func testUnrecordedLastNightKeepsTheStreak() {
        let result = streak([6, 8, 8, nil])
        XCTAssertEqual(result.current, 2)
        XCTAssertEqual(result.lastNight, .pending)
    }

    func testMissingEarlierNightBreaksTheRun() {
        let result = streak([8, 8, 8, nil, 8, 8])
        XCTAssertEqual(result.current, 2)
        XCTAssertEqual(result.best, 3)
    }

    func testWithinAMinuteOfTheGoalCounts() {
        XCTAssertEqual(streak([8 - 0.5 / 60]).current, 1)
        XCTAssertEqual(streak([8 - 2.0 / 60]).current, 0)
    }

    func testNoNights() {
        XCTAssertEqual(streak([]), .none)
    }
}
