import XCTest
@testable import Stride

/// Issue #20: step length and weight from Apple Health.
final class BodyMeasurementTests: XCTestCase {
    private func detection(stride: Double) -> ActivityDetectionSettings {
        ActivityDetectionSettings(
            jogMinSpeedKmh: 5,
            runMinSpeedKmh: 8,
            walkMinSessionMinutes: 1,
            jogMinSessionMinutes: 1,
            runMinSessionMinutes: 1,
            walkMergeGapSeconds: 120,
            jogMergeGapSeconds: 30,
            runMergeGapSeconds: 10,
            walkStrideMeters: stride
        )
    }

    /// Ten minutes of walking with steps but no distance from Health.
    private func stepOnlyWalk() -> [ActivityBin] {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        return (0..<10).map { minute in
            ActivityBin(
                start: start.addingTimeInterval(Double(minute) * 60),
                steps: 100,
                distanceMeters: 0,
                calories: 0,
                speedMetersPerSecond: nil
            )
        }
    }

    func testWalkDistanceFromStepsUsesHealthStepLength() {
        let bins = stepOnlyWalk()
        let standard = ActivitySessionBuilder.detect(
            bins: bins, workouts: [], detection: detection(stride: 0.76), weightKilograms: 70
        )
        let own = ActivitySessionBuilder.detect(
            bins: bins, workouts: [], detection: detection(stride: 0.65), weightKilograms: 70
        )
        XCTAssertEqual(standard.byKind[.walk]?.distanceMeters ?? 0, 760, accuracy: 0.5)
        XCTAssertEqual(own.byKind[.walk]?.distanceMeters ?? 0, 650, accuracy: 0.5)
    }

    func testStepLengthDoesNotChangeHowWalksAreClassified() {
        let own = ActivitySessionBuilder.detect(
            bins: stepOnlyWalk(), workouts: [], detection: detection(stride: 1.1), weightKilograms: 70
        )
        XCTAssertEqual(own.byKind[.jog]?.distanceMeters ?? 0, 0, "a long step length must not turn a walk into a jog")
        XCTAssertEqual(own.byKind[.walk]?.distanceMeters ?? 0, 1_100, accuracy: 0.5)
    }

    func testOnlyWalkingUsesTheHealthStepLength() {
        let settings = detection(stride: 0.65)
        XCTAssertEqual(settings.strideMeters(for: .walk), 0.65)
        XCTAssertEqual(settings.strideMeters(for: .jog), ActivityKind.jog.strideMeters)
        XCTAssertEqual(settings.strideMeters(for: .run), ActivityKind.run.strideMeters)
    }

    func testDefaultWalkGoalFollowsStepLength() {
        XCTAssertEqual(GoalDefaults.dailyWalkKm(strideMeters: 0.76), 3.0, accuracy: 0.001)
        XCTAssertEqual(GoalDefaults.dailyWalkKm(strideMeters: 0.65), 2.6, accuracy: 0.001)
        XCTAssertEqual(GoalDefaults.dailyWalkKm, 3.0, accuracy: 0.001)
    }

    func testHealthRangesRejectNonsense() {
        XCTAssertTrue(AppSettings.healthWeightRange.contains(72))
        XCTAssertFalse(AppSettings.healthWeightRange.contains(5))
        XCTAssertTrue(AppSettings.healthStepLengthRange.contains(0.7))
        XCTAssertFalse(AppSettings.healthStepLengthRange.contains(2.5))
    }
}
