import XCTest
@testable import Stride

final class StepStreakTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        return calendar
    }

    /// Noon on 10 March 2026 in Riyadh.
    private var today: Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 12))!
    }

    /// Steps by day, oldest first, ending today.
    private func history(_ steps: [Int]) -> [Date: Int] {
        var result: [Date: Int] = [:]
        for (index, count) in steps.enumerated() {
            let offset = index - (steps.count - 1)
            let day = calendar.date(byAdding: .day, value: offset, to: today)!
            result[day] = count
        }
        return result
    }

    private func streak(_ steps: [Int], goal: Int = 5_000) -> StepStreak {
        StepStreak.compute(stepsByDay: history(steps), goal: goal, today: today, calendar: calendar)
    }

    func testTodayNotYetMetKeepsStreak() {
        // Three days met, today still short: the streak stands at 3.
        XCTAssertEqual(streak([6_000, 7_000, 5_000, 1_200]), StepStreak(current: 3, best: 3, todayMet: false))
    }

    func testTodayMetAddsADay() {
        XCTAssertEqual(streak([6_000, 7_000, 5_000, 8_000]), StepStreak(current: 4, best: 4, todayMet: true))
    }

    func testMissedYesterdayBreaksStreak() {
        XCTAssertEqual(streak([6_000, 7_000, 100, 0]).current, 0)
        XCTAssertEqual(streak([6_000, 7_000, 100, 9_000]).current, 1)
    }

    func testBestIsLongestRunInHistory() {
        let result = streak([6_000, 6_000, 6_000, 6_000, 10, 6_000, 6_000, 0])
        XCTAssertEqual(result.current, 2)
        XCTAssertEqual(result.best, 4)
    }

    func testMissingDayCountsAsNotMet() {
        var steps = history([6_000, 6_000, 6_000, 6_000])
        steps.removeValue(forKey: calendar.date(byAdding: .day, value: -2, to: today)!)
        let result = StepStreak.compute(stepsByDay: steps, goal: 5_000, today: today, calendar: calendar)
        XCTAssertEqual(result.current, 2)
        XCTAssertEqual(result.best, 2)
    }

    func testNoGoalOrNoStepsIsNoStreak() {
        XCTAssertEqual(streak([6_000, 6_000], goal: 0), .none)
        XCTAssertEqual(StepStreak.compute(stepsByDay: [:], goal: 5_000, today: today, calendar: calendar), .none)
    }

    func testWidgetStreakOnLaterDays() {
        let asOf = calendar.startOfDay(for: today)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let later = calendar.date(byAdding: .day, value: 2, to: today)!

        let met = WidgetStreak(asOf: asOf, streak: StepStreak(current: 4, best: 6, todayMet: true))
        XCTAssertEqual(met.current(on: today, calendar: calendar), 4)
        XCTAssertTrue(met.todayMet(on: today, calendar: calendar))
        XCTAssertEqual(met.current(on: tomorrow, calendar: calendar), 4, "tomorrow hasn't ended")
        XCTAssertFalse(met.todayMet(on: tomorrow, calendar: calendar))
        XCTAssertEqual(met.current(on: later, calendar: calendar), 0)

        let pending = WidgetStreak(asOf: asOf, streak: StepStreak(current: 3, best: 6, todayMet: false))
        XCTAssertEqual(pending.current(on: today, calendar: calendar), 3)
        XCTAssertEqual(pending.current(on: tomorrow, calendar: calendar), 0, "the day it was written ended unmet")
    }

    func testOldSnapshotsDecodeWithoutStreak() throws {
        let json = #"{"updatedAt":0,"usesMetric":true,"enabledTabRaws":["stepper"],"modes":[]}"#
        let snapshot = try JSONDecoder().decode(WidgetSnapshot.self, from: Data(json.utf8))
        XCTAssertNil(snapshot.stepStreak)
    }
}
