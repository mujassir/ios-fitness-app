import XCTest
@testable import Stride

final class PeriodComparisonTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    func testVerdictUsesTenPercentBand() {
        XCTAssertEqual(ComparisonVerdict.between(current: 95, average: 100), .near)
        XCTAssertEqual(ComparisonVerdict.between(current: 110, average: 100), .near)
        XCTAssertEqual(ComparisonVerdict.between(current: 89, average: 100), .below)
        XCTAssertEqual(ComparisonVerdict.between(current: 111, average: 100), .above)
    }

    func testVerdictWithNoUsualActivity() {
        XCTAssertEqual(ComparisonVerdict.between(current: 0, average: 0), .near)
        XCTAssertEqual(ComparisonVerdict.between(current: 50, average: 0), .above)
    }

    func testSpanIsSplitAcrossSlotsByOverlap() {
        // 30 minutes from 10 to 40, over 15-minute slots: 5, 15, 10 minutes.
        let spans = [(start.addingTimeInterval(600), start.addingTimeInterval(2400), 30.0)]
        let slots = PeriodComparison.slotTotals(start: start, slotLength: 900, count: 4, spans: spans)
        XCTAssertEqual(slots[0], 5, accuracy: 0.0001)
        XCTAssertEqual(slots[1], 15, accuracy: 0.0001)
        XCTAssertEqual(slots[2], 10, accuracy: 0.0001)
        XCTAssertEqual(slots[3], 0, accuracy: 0.0001)
    }

    func testSpansOutsideThePeriodAreIgnored() {
        let spans = [
            (start.addingTimeInterval(-600), start.addingTimeInterval(-60), 10.0),
            (start.addingTimeInterval(3600), start.addingTimeInterval(3660), 10.0)
        ]
        let slots = PeriodComparison.slotTotals(start: start, slotLength: 900, count: 4, spans: spans)
        XCTAssertEqual(slots.reduce(0, +), 0)
    }

    func testFinishedPeriodComparesFullTotals() {
        let comparison = PeriodComparison.make(
            scope: .day,
            start: start,
            end: start.addingTimeInterval(4 * 900),
            currentSlots: [1, 2, 3, 4],
            previousSlots: [[2, 2, 2, 2], [4, 4, 4, 4]],
            now: start.addingTimeInterval(10_000)
        )
        XCTAssertNil(comparison.nowPosition)
        XCTAssertEqual(comparison.current, [1, 3, 6, 10])
        XCTAssertEqual(comparison.average, [3, 6, 9, 12])
        XCTAssertEqual(comparison.currentValue, 10)
        XCTAssertEqual(comparison.averageValue, 12)
        XCTAssertEqual(comparison.verdict, .below)
    }

    func testCurrentPeriodStopsAtNowAndReadsAverageThere() {
        // Now is halfway through the third slot.
        let comparison = PeriodComparison.make(
            scope: .day,
            start: start,
            end: start.addingTimeInterval(4 * 900),
            currentSlots: [10, 10, 10, 0],
            previousSlots: [[10, 10, 10, 10]],
            now: start.addingTimeInterval(2.5 * 900)
        )
        XCTAssertEqual(comparison.nowPosition ?? -1, 2.5, accuracy: 0.0001)
        XCTAssertEqual(comparison.current, [10, 20, 30])
        XCTAssertEqual(comparison.averageValue, 25, accuracy: 0.0001)
        XCTAssertEqual(comparison.verdict, .above)
    }

    func testValueAtPositionInterpolates() {
        let cumulative = [10.0, 30.0]
        XCTAssertEqual(PeriodComparison.value(of: cumulative, at: 0), 0)
        XCTAssertEqual(PeriodComparison.value(of: cumulative, at: 0.5), 5, accuracy: 0.0001)
        XCTAssertEqual(PeriodComparison.value(of: cumulative, at: 1.5), 20, accuracy: 0.0001)
        XCTAssertEqual(PeriodComparison.value(of: cumulative, at: 2), 30)
        XCTAssertEqual(PeriodComparison.value(of: cumulative, at: 5), 30)
    }
}
