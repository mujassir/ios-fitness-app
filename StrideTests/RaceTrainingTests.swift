import XCTest
@testable import Stride

/// Marathon runners: race goal, race-distance bests, estimated times and
/// weekly running distance.
final class RaceTrainingTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        calendar.firstWeekday = 1
        return calendar
    }

    private func day(_ month: Int, _ day: Int, year: Int = 2026, hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// A session of one-minute samples at a steady speed.
    private func session(_ kind: ActivityKind, start: Date, minutes: Int, speedKmh: Double) -> HealthActivitySession {
        let perMinute = speedKmh / 3.6 * 60
        let samples = (0..<minutes).map { index in
            SessionSample(bin: ActivityBin(
                start: start.addingTimeInterval(Double(index) * 60),
                steps: 160,
                distanceMeters: perMinute,
                calories: 10,
                speedMetersPerSecond: speedKmh / 3.6
            ))
        }
        return HealthActivitySession(
            id: UUID(),
            kind: kind,
            start: start,
            duration: Double(minutes) * 60,
            distanceMeters: perMinute * Double(minutes),
            calories: 10 * Double(minutes),
            steps: 160 * minutes,
            source: .workout,
            samples: samples
        )
    }

    // MARK: Race-distance bests

    func testHalfAndMarathonAreTimedToTheirFullDistance() throws {
        // 12 km/h for 215 minutes: 43 km.
        let run = session(.run, start: day(3, 1, hour: 6), minutes: 215, speedKmh: 12)
        let bests = PersonalBests.compute(sessions: [run], days: [], calendar: calendar)
        let speed = 12 / 3.6
        XCTAssertEqual(try XCTUnwrap(bests[.fastestHalfMarathon]).value, PersonalBests.halfMarathon / speed, accuracy: 2)
        XCTAssertEqual(try XCTUnwrap(bests[.fastestMarathon]).value, PersonalBests.marathon / speed, accuracy: 2)
        // Whole distances keep their old times.
        XCTAssertEqual(try XCTUnwrap(bests[.fastest10K]).value, 3000, accuracy: 3)
    }

    func testFortyTwoKilometresIsNotAMarathon() {
        let run = session(.run, start: day(3, 1, hour: 6), minutes: 210, speedKmh: 12) // 42.0 km
        let bests = PersonalBests.compute(sessions: [run], days: [], calendar: calendar)
        XCTAssertNil(bests[.fastestMarathon])
        XCTAssertNotNil(bests[.fastestHalfMarathon])
    }

    func testFastestStretchOfALongRun() throws {
        // 30 minutes at 10 km/h, then 110 minutes at 12 km/h: the half is in the fast part.
        let slow = session(.run, start: day(3, 1, hour: 6), minutes: 30, speedKmh: 10)
        let fast = session(.run, start: day(3, 1, hour: 6).addingTimeInterval(1800), minutes: 110, speedKmh: 12)
        let combined = HealthActivitySession(
            id: UUID(),
            kind: .run,
            start: slow.start,
            duration: slow.duration + fast.duration,
            distanceMeters: slow.distanceMeters + fast.distanceMeters,
            calories: 0,
            steps: 0,
            source: .workout,
            samples: slow.samples + fast.samples
        )
        let time = try XCTUnwrap(PersonalBests.fastestTime(over: PersonalBests.halfMarathon, in: combined))
        XCTAssertEqual(time, PersonalBests.halfMarathon / (12 / 3.6), accuracy: 2)
    }

    // MARK: Race goal

    func testDaysToGoAndPhase() {
        let race = RaceGoal(date: day(4, 12, hour: 7), distance: .marathon)
        XCTAssertEqual(race.daysToGo(now: day(3, 1, hour: 23), calendar: calendar), 42)
        XCTAssertEqual(race.phase(now: day(3, 1, hour: 23), calendar: calendar), .upcoming(days: 42))
        XCTAssertEqual(race.phase(now: day(4, 12, hour: 22), calendar: calendar), .raceDay)
        XCTAssertEqual(race.phase(now: day(4, 15), calendar: calendar), .finished(daysAgo: 3))
        XCTAssertEqual(race.phase(now: day(4, 20), calendar: calendar), .expired)
    }

    func testDaysToGoOnAHijriCalendar() {
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = calendar.timeZone
        let race = RaceGoal(date: day(4, 12, hour: 7), distance: .half)
        XCTAssertEqual(race.daysToGo(now: day(3, 1, hour: 23), calendar: hijri), 42)
    }

    func testGoalPaceAndTitle() throws {
        let race = RaceGoal(date: day(4, 12), distance: .marathon, goalSeconds: 4 * 3600)
        XCTAssertEqual(try XCTUnwrap(race.goalSecondsPerMeter) * 1000, 341.3, accuracy: 0.1) // 5:41 a km
        XCTAssertEqual(race.meters, 42_195)
        let custom = RaceGoal(name: "  ", date: day(4, 12), distance: .custom, customMeters: 15_000)
        XCTAssertEqual(custom.meters, 15_000)
        XCTAssertNil(custom.goalSecondsPerMeter)
    }

    func testRaceGoalSurvivesEncoding() throws {
        let race = RaceGoal(name: "Riyadh Marathon", date: day(2, 1), distance: .marathon, goalSeconds: 13_500, createdAt: day(1, 1))
        let decoded = try JSONDecoder().decode(RaceGoal.self, from: JSONEncoder().encode(race))
        XCTAssertEqual(decoded, race)
    }

    // MARK: Estimated times

    func testRiegel() {
        let marathon = RacePredictions.riegel(seconds: 3000, from: 10_000, to: PersonalBests.marathon)
        XCTAssertEqual(marathon, 3000 * pow(4.2195, 1.06), accuracy: 0.01)
    }

    func testPredictionsUseTheClosestRecentEffort() throws {
        let now = day(3, 20, hour: 12)
        let recent = session(.run, start: day(3, 10, hour: 6), minutes: 60, speedKmh: 12) // 12 km
        let old = session(.run, start: day(1, 1, hour: 6), minutes: 60, speedKmh: 15)
        let predictions = RacePredictions.compute(sessions: [recent, old], now: now, calendar: calendar)
        let byDistance = Dictionary(uniqueKeysWithValues: predictions.map { ($0.distance, $0) })

        let fiveK = try XCTUnwrap(byDistance[.fiveK])
        XCTAssertEqual(fiveK.sourceMeters, 5000)
        XCTAssertEqual(fiveK.seconds, 1500, accuracy: 2)
        let marathon = try XCTUnwrap(byDistance[.marathon])
        XCTAssertEqual(marathon.sourceMeters, 10_000)
        XCTAssertEqual(marathon.seconds, 3000 * pow(4.2195, 1.06), accuracy: 5)
        XCTAssertEqual(marathon.sourceDate, recent.start)
    }

    func testNoMarathonEstimateWithoutTenKilometres() {
        let now = day(3, 20, hour: 12)
        let run = session(.run, start: day(3, 10, hour: 6), minutes: 35, speedKmh: 12) // 7 km
        let predictions = RacePredictions.compute(sessions: [run], now: now, calendar: calendar)
        XCTAssertEqual(predictions.map(\.distance), [.fiveK, .tenK, .half])
        XCTAssertTrue(RacePredictions.compute(
            sessions: [session(.run, start: day(3, 10), minutes: 20, speedKmh: 12)],
            now: now,
            calendar: calendar
        ).isEmpty)
    }

    // MARK: Weekly running

    func testTrainingWeeksCountRunningOnly() {
        let now = day(3, 20, hour: 12) // a Friday; the week starts Sunday 15 March
        let sessions = [
            session(.run, start: day(3, 16, hour: 6), minutes: 60, speedKmh: 12),  // 12 km
            session(.run, start: day(3, 18, hour: 6), minutes: 30, speedKmh: 12),  // 6 km
            session(.jog, start: day(3, 19, hour: 6), minutes: 60, speedKmh: 8),
            session(.run, start: day(3, 9, hour: 6), minutes: 100, speedKmh: 12)   // last week, 20 km
        ]
        let weeks = TrainingWeeks.compute(sessions: sessions, weeks: 3, now: now, calendar: calendar)
        XCTAssertEqual(weeks.map(\.start), [day(3, 1), day(3, 8), day(3, 15)])
        XCTAssertEqual(weeks[2].meters, 18_000, accuracy: 1)
        XCTAssertEqual(weeks[2].longestMeters, 12_000, accuracy: 1)
        XCTAssertEqual(weeks[2].runs, 2)
        XCTAssertEqual(weeks[1].longestMeters, 20_000, accuracy: 1)
        XCTAssertEqual(weeks[0].meters, 0)
    }

    func testWeekCountFollowsTheRace() {
        let now = day(3, 20)
        XCTAssertEqual(TrainingWeeks.weekCount(race: nil, now: now, calendar: calendar), 12)
        let recent = RaceGoal(date: day(5, 1), distance: .marathon, createdAt: day(3, 1))
        XCTAssertEqual(TrainingWeeks.weekCount(race: recent, now: now, calendar: calendar), 12)
        let long = RaceGoal(date: day(5, 1), distance: .marathon, createdAt: day(11, 1, year: 2025))
        XCTAssertEqual(TrainingWeeks.weekCount(race: long, now: now, calendar: calendar), 20)
    }
}
