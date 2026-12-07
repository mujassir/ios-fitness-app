import XCTest
@testable import Stride

final class SleepNightTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour, minute: minute))!
    }

    func testNightBelongsToTheMorningItEnds() {
        XCTAssertEqual(SleepNightBuilder.nightDate(forEnd: date(10, 7), calendar: calendar), date(10, 0))
        // An evening record counts for the next day.
        XCTAssertEqual(SleepNightBuilder.nightDate(forEnd: date(10, 23), calendar: calendar), date(11, 0))
        // An afternoon nap stays with that day.
        XCTAssertEqual(SleepNightBuilder.nightDate(forEnd: date(10, 15), calendar: calendar), date(10, 0))
    }

    func testOverlappingSourcesAreNotCountedTwice() {
        let samples = [
            SleepSample(start: date(9, 22), end: date(10, 7), stage: .inBed),
            // iPhone: plain asleep over the whole night.
            SleepSample(start: date(9, 23), end: date(10, 6), stage: .asleep),
            // Watch: stages for the same night.
            SleepSample(start: date(9, 23), end: date(10, 1), stage: .core),
            SleepSample(start: date(10, 1), end: date(10, 2), stage: .deep),
            SleepSample(start: date(10, 2), end: date(10, 2, 30), stage: .awake),
            SleepSample(start: date(10, 2, 30), end: date(10, 6), stage: .rem),
        ]
        let nights = SleepNightBuilder.nights(from: samples, calendar: calendar)
        let night = try! XCTUnwrap(nights[date(10, 0)])
        XCTAssertEqual(nights.count, 1)
        XCTAssertEqual(night.asleep, 6.5 * 3600, accuracy: 1)
        XCTAssertEqual(night.inBed, 9 * 3600, accuracy: 1)
        XCTAssertEqual(night.duration(of: .deep), 3600, accuracy: 1)
        XCTAssertEqual(night.duration(of: .asleep), 0, accuracy: 1)
        XCTAssertEqual(night.bedtime, date(9, 22))
        XCTAssertEqual(night.wakeTime, date(10, 7))
        XCTAssertEqual(night.wakeUps, 1)
        XCTAssertTrue(night.hasStages)
    }

    func testUnstagedNightKeepsPlainAsleep() {
        let samples = [SleepSample(start: date(9, 23), end: date(10, 6), stage: .asleep)]
        let night = try! XCTUnwrap(SleepNightBuilder.nights(from: samples, calendar: calendar)[date(10, 0)])
        XCTAssertEqual(night.asleep, 7 * 3600, accuracy: 1)
        XCTAssertFalse(night.hasStages)
        XCTAssertEqual(night.efficiency ?? 0, 1, accuracy: 0.001)
    }

    func testAverageBedtimeAcrossMidnight() {
        let a = SleepNight(date: date(10, 0), segments: [
            SleepSegment(start: date(9, 23), end: date(10, 7), stage: .asleep)
        ])
        let b = SleepNight(date: date(11, 0), segments: [
            SleepSegment(start: date(11, 1), end: date(11, 8), stage: .asleep)
        ])
        let summary = SleepPeriodSummary(nights: [a, b])
        // 11 pm and 1 am average to midnight, not noon.
        XCTAssertEqual(summary.averageBedtimeHours ?? 0, 12, accuracy: 0.01)
        XCTAssertEqual(summary.averageAsleep, 7.5 * 3600, accuracy: 1)
        XCTAssertEqual(summary.nightsMeeting(goalHours: 7.5), 1)
        XCTAssertEqual(summary.bedtimeSpreadMinutes ?? 0, 60, accuracy: 0.1)
    }
}
