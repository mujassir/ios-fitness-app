import XCTest
@testable import Stride

/// The Race tab: finding a race in a day of Health data, how it was moved,
/// and the tips it gives.
final class RaceResultTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        return calendar
    }

    private let detection = ActivityDetectionSettings(
        jogMinSpeedKmh: 5,
        runMinSpeedKmh: 8,
        walkMinSessionMinutes: 10,
        jogMinSessionMinutes: 5,
        runMinSessionMinutes: 5,
        walkMergeGapSeconds: 120,
        jogMergeGapSeconds: 30,
        runMergeGapSeconds: 10
    )

    private func at(_ hour: Int, _ minute: Int = 0, day: Int = 6) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 2, day: day, hour: hour, minute: minute))!
    }

    /// Minutes at a steady speed; no bins at all for a speed of 0.
    private func bins(from start: Date, _ blocks: [(minutes: Int, kmh: Double, steps: Double)]) -> [ActivityBin] {
        var result: [ActivityBin] = []
        var minute = 0
        for block in blocks {
            for _ in 0..<block.minutes {
                if block.kmh > 0 {
                    result.append(ActivityBin(
                        start: start.addingTimeInterval(Double(minute) * 60),
                        steps: block.steps,
                        distanceMeters: block.kmh / 3.6 * 60,
                        calories: 10,
                        speedMetersPerSecond: block.kmh / 3.6
                    ))
                }
                minute += 1
            }
        }
        return result
    }

    private func find(_ meters: Double, _ bins: [ActivityBin], workouts: [RaceWindow] = []) -> RaceResult? {
        RaceFinder.find(
            meters: meters, on: at(12), bins: bins, workouts: workouts, detection: detection, calendar: calendar
        )
    }

    // MARK: Finding the race

    func testRaceKeepsRunningJoggingWalkingAndStopsTogether() throws {
        // 10 km run, 6 km jogged, a 5 minute stop, 5 km walked: 21 km, plus a bit.
        let race = bins(from: at(6), [(50, 12, 170), (50, 7.2, 150), (5, 0, 0), (64, 4.9, 110)])
        let result = try XCTUnwrap(find(PersonalBests.halfMarathon, race))
        XCTAssertEqual(result.part(.run).duration, 3000, accuracy: 1)
        XCTAssertEqual(result.part(.run).meters, 10_000, accuracy: 1)
        XCTAssertEqual(result.part(.jog).meters, 6000, accuracy: 1)
        XCTAssertEqual(result.part(.stopped).duration, 300, accuracy: 1)
        XCTAssertEqual(result.part(.walk).meters, PersonalBests.halfMarathon - 16_000, accuracy: 1)
        // The parts are the whole race, and steps aren't counted twice.
        XCTAssertEqual(result.parts.reduce(0) { $0 + $1.duration }, result.elapsed, accuracy: 0.01)
        XCTAssertEqual(result.parts.reduce(0) { $0 + $1.meters }, result.meters, accuracy: 0.01)
        XCTAssertEqual(result.parts.reduce(0) { $0 + $1.steps }, Double(result.steps), accuracy: 1)
        XCTAssertEqual(result.segments.map(\.movement), [.run, .jog, .stopped, .walk])
    }

    func testWalkToTheStartAndHomeIsLeftOut() throws {
        let day = bins(from: at(6), [(20, 4, 100), (60, 10, 165), (20, 4, 100)])
        let result = try XCTUnwrap(find(10_000, day))
        XCTAssertEqual(result.start, at(6, 20))
        XCTAssertEqual(result.elapsed, 3600, accuracy: 1)
        XCTAssertEqual(result.part(.walk).duration, 0)
    }

    func testWorkoutIsUsedFromStartToEnd() throws {
        // The watch read 10.3 km and was paused for 3 minutes.
        let day = bins(from: at(6), [(30, 10.3, 165), (3, 0, 0), (30, 10.3, 165)])
        let result = try XCTUnwrap(find(10_000, day, workouts: [RaceWindow(start: at(6), end: at(7, 3))]))
        XCTAssertEqual(result.elapsed, 63 * 60, accuracy: 0.01)
        XCTAssertEqual(result.measuredMeters, 10_300, accuracy: 1)
        XCTAssertEqual(result.meters, 10_000)
        XCTAssertEqual(result.splits(unitMeters: 1000).count, 10)
        XCTAssertEqual(result.part(.stopped).duration, 180, accuracy: 0.01)
    }

    func testWorkoutOfAnotherDistanceIsIgnored() throws {
        // A 2 km warm-up workout, then the race without one.
        let day = bins(from: at(6), [(12, 10, 160), (30, 0, 0), (60, 10, 165)])
        let result = try XCTUnwrap(find(10_000, day, workouts: [RaceWindow(start: at(6), end: at(6, 12))]))
        XCTAssertEqual(result.start, at(6, 42))
    }

    func testRaceMeasuredALittleShortStillCounts() throws {
        let day = bins(from: at(6), [(58, 10, 165)]) // 9.67 km
        let result = try XCTUnwrap(find(10_000, day))
        XCTAssertEqual(result.elapsed, 58 * 60, accuracy: 0.01)
        XCTAssertNil(find(10_000, bins(from: at(6), [(50, 10, 165)])))
    }

    func testEverydayWalkingIsNotARace() {
        // 6 km over the day in short walks.
        let day = (8..<20).flatMap { bins(from: at($0), [(6, 5, 110)]) }
        XCTAssertNil(find(5000, day))
    }

    func testRaceOnAnotherDayIsNotFound() {
        XCTAssertNil(find(10_000, bins(from: at(1, day: 7), [(70, 10, 165)])))
    }

    func testStepsWithoutDistanceUseTheStride() throws {
        let day = (0..<70).map {
            ActivityBin(start: at(6).addingTimeInterval(Double($0) * 60), steps: 120, distanceMeters: 0, calories: 0)
        }
        let result = try XCTUnwrap(find(5000, day))
        XCTAssertEqual(result.elapsed, 5000 / (120 * detection.walkStrideMeters) * 60, accuracy: 1)
    }

    // MARK: Splits

    func testSplitsAddUpToTheRace() throws {
        let result = try XCTUnwrap(find(PersonalBests.marathon, bins(from: at(6), [(150, 12, 170), (120, 7, 150)])))
        let splits = result.splits(unitMeters: 5000)
        XCTAssertEqual(splits.count, 9)
        XCTAssertEqual(splits[8].meters, 2195, accuracy: 0.01)
        XCTAssertEqual(splits.reduce(0) { $0 + $1.duration }, result.elapsed, accuracy: 0.01)
        XCTAssertEqual(splits[0].duration, 1500, accuracy: 1)
        XCTAssertEqual(result.firstHalf + result.secondHalf, result.elapsed, accuracy: 0.01)
    }

    // MARK: Tips

    private func tips(_ meters: Double, _ blocks: [(minutes: Int, kmh: Double, steps: Double)], goal: Double? = nil) throws -> [RaceTip] {
        let result = try XCTUnwrap(find(meters, bins(from: at(6), blocks)))
        return RaceTips.make(for: result, finishSeconds: result.elapsed, goalSeconds: goal)
    }

    func testTiringMarathonGetsThreeThingsToWorkOn() throws {
        // 30 km run, then jogging and walking with a long stop.
        let tips = try tips(PersonalBests.marathon, [(150, 12, 170), (30, 7, 150), (12, 0, 0), (60, 6, 145), (45, 4.5, 105)])
        let improve = tips.filter { !$0.isStrength }
        XCTAssertEqual(improve.count, 3)
        guard case .lateWalking(let meters, let from) = improve[0] else { return XCTFail("\(improve)") }
        XCTAssertGreaterThan(meters, 2000)
        XCTAssertGreaterThan(from, 35_000)
        guard case .slowerSecondHalf(let seconds, let started, let even) = improve[1] else { return XCTFail("\(improve)") }
        XCTAssertGreaterThan(seconds, 600)
        XCTAssertLessThan(started, even)
        guard case .longStops(let stopped) = improve[2] else { return XCTFail("\(improve)") }
        XCTAssertEqual(stopped, 720, accuracy: 1)
    }

    func testSteadyRaceGetsOnlyPraise() throws {
        let tips = try tips(10_000, [(61, 10, 165)], goal: 3700)
        XCTAssertEqual(tips.count, RaceTips.maxStrengths)
        guard case .metGoal(let seconds) = tips[0] else { return XCTFail("\(tips)") }
        XCTAssertEqual(seconds, 100, accuracy: 1)
        XCTAssertEqual(tips[1], .evenPace)
    }

    func testWalkedRaceIsNotToldOffForWalking() throws {
        let tips = try tips(10_000, [(125, 4.9, 110)])
        XCTAssertTrue(tips.allSatisfy(\.isStrength), "\(tips)")
    }

    func testPlannedWalkBreaksAreFine() throws {
        // Four minutes running, one walking, all the way.
        let tips = try tips(10_000, Array(repeating: [(4, 10.0, 165.0), (1, 4.9, 110.0)], count: 15).flatMap { $0 }
            .map { (minutes: $0.0, kmh: $0.1, steps: $0.2) })
        XCTAssertTrue(tips.allSatisfy(\.isStrength), "\(tips)")
    }

    func testTempoDrop() throws {
        let tips = try tips(10_000, [(30, 10, 170), (31, 10, 150)])
        guard case .tempoDrop(let early, let late)? = tips.first else { return XCTFail("\(tips)") }
        XCTAssertEqual(early, 170, accuracy: 1)
        XCTAssertEqual(late, 150, accuracy: 1)
    }

    // MARK: Saved races and suggestions

    func testPastRaceComesFromTheGoalAndSurvivesEncoding() throws {
        let goal = RaceGoal(name: "Riyadh", date: at(7), distance: .half, goalSeconds: 7200)
        var race = PastRace(goal)
        XCTAssertTrue(race.matches(goal, calendar: calendar))
        XCTAssertFalse(race.matches(RaceGoal(date: at(7), distance: .marathon), calendar: calendar))
        XCTAssertFalse(race.matches(RaceGoal(date: at(7, day: 8), distance: .half), calendar: calendar))
        race.officialSeconds = 7100
        XCTAssertEqual(try JSONDecoder().decode(PastRace.self, from: JSONEncoder().encode(race)), race)
    }

    func testSuggestionsAreLongRacesNotAlreadyAdded() {
        func session(_ meters: Double, day: Int) -> HealthActivitySession {
            HealthActivitySession(
                id: UUID(), kind: .run, start: at(6, day: day), duration: meters / 3,
                distanceMeters: meters, calories: 0, steps: 0, source: .workout, samples: []
            )
        }
        let found = RaceSuggestions.find(sessions: [
            session(10_000, day: 1), session(21_200, day: 2), session(30_000, day: 3),
            session(42_600, day: 4), session(21_100, day: 5)
        ])
        XCTAssertEqual(found.map(\.distance), [.half, .marathon, .half])
        let open = RaceSuggestions.open(
            found,
            races: [PastRace(date: at(12, day: 4), distance: .marathon)],
            dismissed: [at(6, day: 5)],
            calendar: calendar
        )
        XCTAssertEqual(open.map(\.start), [at(6, day: 2)])
    }

    func testRaceTabHasNoRing() {
        XCTAssertFalse(ActivityTab.race.isActivity)
        XCTAssertFalse(ActivityTab.defaultEnabled.contains(.race))
    }

    func testOrganisedRaceKeepsItsNameAsAPastRace() throws {
        let event = try XCTUnwrap(RaceEvent.event(id: "riyadh-2027"))
        var goal = RaceGoal(date: event.date(), distance: .half)
        goal.eventID = event.id
        let past = PastRace(goal)
        XCTAssertEqual(past.name, String(localized: event.name))
        XCTAssertTrue(past.matches(goal))
    }
}
