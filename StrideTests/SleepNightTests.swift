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

    // MARK: Issue #32

    private let watch = SleepSource(id: "com.apple.health.watch", isWatch: true)
    private let otherApp = SleepSource(id: "com.example.sleepapp", isWatch: false)

    func testAfternoonNapIsNotPartOfTheMainSleep() {
        let samples = [
            SleepSample(start: date(9, 23), end: date(10, 7), stage: .core, source: watch),
            // Nap from 2 to 3 pm the same day.
            SleepSample(start: date(10, 14), end: date(10, 15), stage: .core, source: watch),
        ]
        let night = try! XCTUnwrap(SleepNightBuilder.nights(from: samples, calendar: calendar)[date(10, 0)])
        XCTAssertEqual(night.asleep, 8 * 3600, accuracy: 1)
        XCTAssertEqual(night.bedtime, date(9, 23))
        XCTAssertEqual(night.wakeTime, date(10, 7))
        XCTAssertEqual(night.naps.count, 1)
        XCTAssertEqual(night.naps.first?.start, date(10, 14))
        XCTAssertEqual(night.naps.first?.asleep ?? 0, 3600, accuracy: 1)
        XCTAssertEqual(night.totalAsleep, 9 * 3600, accuracy: 1)
    }

    func testShortGapStaysInTheMainSleep() {
        let samples = [
            SleepSample(start: date(9, 23), end: date(10, 2), stage: .core, source: watch),
            // 40 minutes with no record, then sleep again.
            SleepSample(start: date(10, 2, 40), end: date(10, 6), stage: .core, source: watch),
        ]
        let night = try! XCTUnwrap(SleepNightBuilder.nights(from: samples, calendar: calendar)[date(10, 0)])
        XCTAssertTrue(night.naps.isEmpty)
        // The gap counts as time in bed and as a wake-up.
        XCTAssertEqual(night.inBed, 7 * 3600, accuracy: 1)
        XCTAssertEqual(night.wakeUps, 1)
        XCTAssertEqual(night.efficiency ?? 0, (6 * 3600 + 20 * 60) / (7 * 3600), accuracy: 0.001)
    }

    func testWatchIsPreferredOverAnotherApp() {
        let samples = [
            // Watch: stages with an hour awake.
            SleepSample(start: date(9, 23), end: date(10, 2), stage: .core, source: watch),
            SleepSample(start: date(10, 2), end: date(10, 3), stage: .awake, source: watch),
            SleepSample(start: date(10, 3), end: date(10, 6), stage: .deep, source: watch),
            // Another app thinks the whole night was asleep, and longer.
            SleepSample(start: date(9, 22), end: date(10, 7), stage: .asleep, source: otherApp),
        ]
        let night = try! XCTUnwrap(SleepNightBuilder.nights(from: samples, calendar: calendar)[date(10, 0)])
        XCTAssertEqual(night.asleep, 6 * 3600, accuracy: 1)
        XCTAssertEqual(night.awake, 3600, accuracy: 1)
        XCTAssertEqual(night.bedtime, date(9, 23))
        XCTAssertEqual(night.wakeUps, 1)
    }

    func testInBedFromAnotherSourceIsKept() {
        let samples = [
            SleepSample(start: date(9, 22), end: date(10, 7), stage: .inBed, source: otherApp),
            SleepSample(start: date(9, 23), end: date(10, 6), stage: .core, source: watch),
        ]
        let night = try! XCTUnwrap(SleepNightBuilder.nights(from: samples, calendar: calendar)[date(10, 0)])
        XCTAssertEqual(night.inBed, 9 * 3600, accuracy: 1)
        XCTAssertEqual(night.asleep, 7 * 3600, accuracy: 1)
    }

    func testBriefAwakeningsAreNotWakeUps() {
        let samples = [
            SleepSample(start: date(9, 23), end: date(10, 1), stage: .core, source: watch),
            // 30 seconds awake: not a wake-up.
            SleepSample(start: date(10, 1), end: date(10, 1, 0).addingTimeInterval(30), stage: .awake, source: watch),
            SleepSample(start: date(10, 1).addingTimeInterval(30), end: date(10, 3), stage: .deep, source: watch),
            // Awake then in bed, 5 minutes together: one wake-up.
            SleepSample(start: date(10, 3), end: date(10, 3, 2), stage: .awake, source: watch),
            SleepSample(start: date(10, 3, 2), end: date(10, 3, 5), stage: .inBed, source: watch),
            SleepSample(start: date(10, 3, 5), end: date(10, 6), stage: .rem, source: watch),
        ]
        let night = try! XCTUnwrap(SleepNightBuilder.nights(from: samples, calendar: calendar)[date(10, 0)])
        XCTAssertEqual(night.wakeUps, 1)
        XCTAssertEqual(night.awakenings.first?.start, date(10, 3))
        XCTAssertEqual(night.awakenings.first?.end, date(10, 3, 5))
    }

    private func night(_ day: Int, hours: Double) -> SleepNight {
        SleepNight(date: date(day, 0), segments: [
            SleepSegment(start: date(day - 1, 23), end: date(day - 1, 23).addingTimeInterval(hours * 3600), stage: .core)
        ])
    }

    func testSleepDebtBuildsUpAndIsPaidBack() {
        var nights: [Date: SleepNight] = [:]
        for (day, hours) in [(4, 7.0), (5, 6.0), (7, 9.0)] {
            nights[date(day, 0)] = night(day, hours: hours)
        }
        // Goal 8 h: 1 h short, 2 h short, no record on the 6th, then 1 h over.
        XCTAssertEqual(SleepInsights.debt(through: date(5, 0), nights: nights, goalHours: 8, calendar: calendar), 3 * 3600, accuracy: 1)
        XCTAssertEqual(SleepInsights.debt(through: date(7, 0), nights: nights, goalHours: 8, calendar: calendar), 2 * 3600, accuracy: 1)
        // Older than a week is forgotten.
        XCTAssertEqual(SleepInsights.debt(through: date(12, 0), nights: nights, goalHours: 8, calendar: calendar), 0, accuracy: 1)
    }

    func testSleepNeedAddsActivityAndDebt() {
        let need = SleepNeed.make(goalHours: 8, debtBefore: 3 * 3600, activeEnergy: 750, usualEnergy: 500)
        XCTAssertEqual(need.baseline, 8 * 3600)
        // Half again the usual energy: half the extra half hour.
        XCTAssertEqual(need.activity, 15 * 60, accuracy: 1)
        // Half the debt is asked back, at most 1 h.
        XCTAssertEqual(need.debt, 3600)
        XCTAssertEqual(need.total, 9.25 * 3600, accuracy: 1)
        XCTAssertEqual(SleepNeed.make(goalHours: 8, debtBefore: 40 * 60, activeEnergy: nil, usualEnergy: nil).debt, 20 * 60)

        let quiet = SleepNeed.make(goalHours: 8, debtBefore: 0, activeEnergy: 200, usualEnergy: 500)
        XCTAssertEqual(quiet.total, 8 * 3600)
    }

    func testTypicalStageShare() {
        let earlier = (1...8).map { index -> SleepNight in
            let start = date(index, 0)
            let deep = Double(index) * 6 * 60 // 6 to 48 minutes
            return SleepNight(date: start, segments: [
                SleepSegment(start: start, end: start.addingTimeInterval(deep), stage: .deep),
                SleepSegment(start: start.addingTimeInterval(deep), end: start.addingTimeInterval(8 * 3600), stage: .core),
            ])
        }
        let range = try! XCTUnwrap(SleepInsights.typicalShare(of: .deep, in: earlier))
        XCTAssertEqual(range.lowerBound, 2.75 * 6 * 60 / (8 * 3600), accuracy: 0.0001)
        XCTAssertEqual(range.upperBound, 6.25 * 6 * 60 / (8 * 3600), accuracy: 0.0001)
        XCTAssertNil(SleepInsights.typicalShare(of: .deep, in: Array(earlier.prefix(4))))
    }
}
