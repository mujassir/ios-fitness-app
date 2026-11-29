import XCTest
@testable import Stride

final class ActivitySessionBuilderTests: XCTestCase {
    private let detection = ActivityDetectionSettings(
        jogMinSpeedKmh: 5,
        runMinSpeedKmh: 8,
        walkMinSessionMinutes: 1,
        jogMinSessionMinutes: 1,
        runMinSessionMinutes: 1,
        walkMergeGapSeconds: 120,
        jogMergeGapSeconds: 30,
        runMergeGapSeconds: 10
    )

    func testShortJogReclassifiedAsWalk() {
        let session = makeSession(kind: .jog, meters: 400)
        let result = session.applyingMinJogRunDistance()
        XCTAssertEqual(result.kind, .walk)
        XCTAssertEqual(result.distanceMeters, 400, accuracy: 0.1)
    }

    func testLongJogStaysJog() {
        let session = makeSession(kind: .jog, meters: 600)
        XCTAssertEqual(session.applyingMinJogRunDistance().kind, .jog)
    }

    func testShortRunReclassifiedAsWalk() {
        let session = makeSession(kind: .run, meters: 499)
        XCTAssertEqual(session.applyingMinJogRunDistance().kind, .walk)
    }

    func testLongRunStaysRun() {
        let session = makeSession(kind: .run, meters: 500)
        XCTAssertEqual(session.applyingMinJogRunDistance().kind, .run)
    }

    func testWalkUnchanged() {
        let session = makeSession(kind: .walk, meters: 100)
        XCTAssertEqual(session.applyingMinJogRunDistance().kind, .walk)
    }

    func testDetectAppliesRuleBeforeAggregation() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        var bins: [ActivityBin] = []
        // ~6 minutes of jogging at ~6 km/h covering ~400 m total.
        for minute in 0..<6 {
            let binStart = start.addingTimeInterval(Double(minute) * 60)
            bins.append(
                ActivityBin(
                    start: binStart,
                    steps: 90,
                    distanceMeters: 66,
                    calories: 8,
                    speedMetersPerSecond: 6 / 3.6
                )
            )
        }
        let result = ActivitySessionBuilder.detect(
            bins: bins,
            workouts: [],
            detection: detection,
            weightKilograms: 70
        )
        let jogMeters = result.byKind[.jog]?.distanceMeters ?? 0
        let walkMeters = result.byKind[.walk]?.distanceMeters ?? 0
        XCTAssertEqual(jogMeters, 0, accuracy: 0.1, "Short jog must not count as jogging")
        XCTAssertGreaterThan(walkMeters, 300)
    }

    private func makeSession(kind: ActivityKind, meters: Double) -> HealthActivitySession {
        HealthActivitySession(
            id: UUID(),
            kind: kind,
            start: .now,
            duration: 600,
            distanceMeters: meters,
            calories: 40,
            steps: 800,
            source: .steps,
            samples: []
        )
    }
}
