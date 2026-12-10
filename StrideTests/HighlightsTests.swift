import XCTest
@testable import Stride

/// Personal bests (#35), Year in Review (#34) and sleep and activity (#39).
final class HighlightsTests: XCTestCase {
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
    private func session(
        _ kind: ActivityKind,
        start: Date,
        minutes: Int,
        speedKmh: Double,
        id: UUID = UUID()
    ) -> HealthActivitySession {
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
            id: id,
            kind: kind,
            start: start,
            duration: Double(minutes) * 60,
            distanceMeters: perMinute * Double(minutes),
            calories: 10 * Double(minutes),
            steps: 160 * minutes,
            source: .steps,
            samples: samples
        )
    }

    private func summary(_ date: Date, steps: Int, meters: Double = 0) -> HealthDaySummary {
        HealthDaySummary(date: date, steps: steps, distanceMeters: meters, calories: 300, exerciseSeconds: 0)
    }

    // MARK: Personal bests

    func testFastestTimesComeFromRunsAndJogs() throws {
        // 12 km/h for 60 minutes: 12 km, 5:00 a km.
        let run = session(.run, start: day(3, 1, hour: 18), minutes: 60, speedKmh: 12)
        let walk = session(.walk, start: day(3, 2, hour: 7), minutes: 30, speedKmh: 30)
        let bests = PersonalBests.compute(sessions: [run, walk], days: [], calendar: calendar)

        XCTAssertEqual(try XCTUnwrap(bests[.fastestKm]).value, 300, accuracy: 1)
        XCTAssertEqual(try XCTUnwrap(bests[.fastest5K]).value, 1500, accuracy: 2)
        XCTAssertEqual(try XCTUnwrap(bests[.fastest10K]).value, 3000, accuracy: 3)
        XCTAssertEqual(try XCTUnwrap(bests[.fastestMile]).value, PersonalBests.mile / (12 / 3.6), accuracy: 1)
        XCTAssertEqual(bests[.fastestKm]?.activity, .run)
        XCTAssertEqual(try XCTUnwrap(bests[.longestWalk]).value, 15_000, accuracy: 1)
    }

    func testTooShortSessionHasNoFastest5K() {
        let run = session(.run, start: day(3, 1, hour: 18), minutes: 20, speedKmh: 12) // 4 km
        let bests = PersonalBests.compute(sessions: [run], days: [], calendar: calendar)
        XCTAssertNotNil(bests[.fastestKm])
        XCTAssertNil(bests[.fastest5K])
    }

    func testImpossibleSpeedIsNotARecord() {
        let glitch = session(.run, start: day(3, 1, hour: 18), minutes: 10, speedKmh: 40)
        let bests = PersonalBests.compute(sessions: [glitch], days: [], calendar: calendar)
        XCTAssertNil(bests[.fastestKm])
        XCTAssertNotNil(bests[.longestRun])
    }

    func testStepRecordsUseDaysAndSundayWeeks() throws {
        let days = [
            summary(day(3, 1), steps: 9_000, meters: 7_000),  // Sunday
            summary(day(3, 2), steps: 12_000, meters: 9_500),
            summary(day(3, 8), steps: 11_000),                // next Sunday
        ]
        let bests = PersonalBests.compute(sessions: [], days: days, calendar: calendar)
        XCTAssertEqual(bests[.mostStepsDay]?.value, 12_000)
        XCTAssertEqual(bests[.mostStepsDay]?.date, day(3, 2))
        XCTAssertEqual(bests[.mostStepsWeek]?.value, 21_000)
        XCTAssertEqual(bests[.mostStepsWeek]?.date, day(3, 1))
        XCTAssertEqual(try XCTUnwrap(bests[.mostDistanceDay]).value, 9_500)
    }

    func testMergeKeepsOlderRecordsAndReplacesScannedOnes() {
        let old = PersonalBest(kind: .longestRun, value: 21_000, date: day(1, 5, year: 2025), activity: .run)
        let stale = PersonalBest(kind: .mostStepsDay, value: 30_000, date: day(6, 1), activity: nil)
        let saved = PersonalBests(records: [old, stale])
        let fresh = PersonalBests(records: [
            PersonalBest(kind: .longestRun, value: 15_000, date: day(5, 1), activity: .run),
            PersonalBest(kind: .mostStepsDay, value: 20_000, date: day(6, 1), activity: nil),
        ])
        let merged = saved.merged(with: fresh, scannedFrom: day(1, 1))
        // Set before the scan and still better: kept.
        XCTAssertEqual(merged[.longestRun], old)
        // Inside the scan: the fresh value wins even when lower.
        XCTAssertEqual(merged[.mostStepsDay]?.value, 20_000)
    }

    func testRecordsFindTheSessionThatSetThem() {
        let run = session(.run, start: day(3, 1, hour: 18), minutes: 60, speedKmh: 12)
        let bests = PersonalBests.compute(sessions: [run], days: [], calendar: calendar)
        let kinds = Set(bests.records(setBy: run).map(\.kind))
        XCTAssertEqual(kinds, [.longestRun, .fastestKm, .fastestMile, .fastest5K, .fastest10K])
        let other = session(.run, start: day(3, 4, hour: 18), minutes: 20, speedKmh: 10)
        XCTAssertTrue(bests.records(setBy: other).isEmpty)
    }

    func testPersonalBestsSurviveEncoding() throws {
        let run = session(.run, start: day(3, 1, hour: 18), minutes: 60, speedKmh: 12)
        let bests = PersonalBests.compute(sessions: [run], days: [summary(day(3, 1), steps: 8_000)], calendar: calendar)
        let decoded = try JSONDecoder().decode(PersonalBests.self, from: JSONEncoder().encode(bests))
        XCTAssertEqual(decoded, bests)
    }

    // MARK: Year in Review

    func testYearInReviewTotalsAndHighlights() throws {
        let today = day(12, 10, hour: 12)
        var days: [HealthDaySummary] = []
        // Last year's day is left out.
        days.append(summary(day(12, 31, year: 2025), steps: 50_000))
        // March: three days at 10k (a streak), then a 2k day.
        for date in 1...3 { days.append(summary(day(3, date), steps: 10_000, meters: 8_000)) }
        days.append(summary(day(3, 4), steps: 2_000, meters: 1_500))
        // June: one big day.
        days.append(summary(day(6, 10), steps: 25_000, meters: 20_000))

        let longRun = session(.run, start: day(6, 10, hour: 6), minutes: 90, speedKmh: 11)
        let jog = session(.jog, start: day(3, 2, hour: 18), minutes: 30, speedKmh: 7)
        var runStats = ActivityKindStats()
        runStats.add(longRun)

        let review = YearInReview.compute(
            year: 2026,
            days: days,
            sessions: [longRun, jog],
            kindStats: [.run: runStats],
            nights: [:],
            stepGoal: 10_000,
            sleepGoalHours: 8,
            today: today,
            calendar: calendar
        )

        XCTAssertEqual(review.steps, 57_000)
        XCTAssertEqual(review.activeDays, 5)
        XCTAssertEqual(review.daysAtStepGoal, 4)
        XCTAssertEqual(review.bestStepStreak, 3)
        XCTAssertEqual(review.bestMonth?.month, day(3, 1))
        XCTAssertEqual(review.bestMonth?.steps, 32_000)
        XCTAssertEqual(review.longestSession?.kind, .run)
        XCTAssertEqual(try XCTUnwrap(review.longestSession).distanceMeters, 16_500, accuracy: 1)
        XCTAssertEqual(review.byKind[.jog]?.sessions, 1)
        XCTAssertEqual(review.byKind[.run]?.sessions, 1)
        XCTAssertEqual(review.lastDay, day(12, 10))
        XCTAssertNil(review.averageSleep)
        XCTAssertFalse(review.isEmpty)
    }

    func testDefaultYearIsLastYearInJanuary() {
        XCTAssertEqual(YearInReview.defaultYear(on: day(1, 15, year: 2027), calendar: calendar), 2026)
        XCTAssertEqual(YearInReview.defaultYear(on: day(12, 10), calendar: calendar), 2026)
        XCTAssertTrue(YearInReview.isSeason(day(12, 1), calendar: calendar))
        XCTAssertTrue(YearInReview.isSeason(day(1, 31, year: 2027), calendar: calendar))
        XCTAssertFalse(YearInReview.isSeason(day(2, 1), calendar: calendar))
    }

    func testPastYearRangeEndsOnItsLastDay() {
        let range = YearInReview.range(of: 2025, today: day(1, 10), calendar: calendar)
        XCTAssertEqual(range.start, day(1, 1, year: 2025))
        XCTAssertEqual(range.end, day(1, 1, year: 2026))
    }

    // MARK: Year in Review on a Hijri phone

    private var hijriPhone: Calendar {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        calendar.firstWeekday = 1
        return calendar
    }

    private func hijriDay(_ month: Int, _ day: Int, year: Int) -> Date {
        hijriPhone.date(from: DateComponents(year: year, month: month, day: day))!
    }

    func testHijriPhoneOffersBothCalendars() {
        XCTAssertEqual(YearCalendar.available(hijriPhone), [.gregorian, .hijri])
        XCTAssertEqual(YearCalendar.available(calendar), [.gregorian])
        XCTAssertEqual(YearCalendar.hijri.calendar(hijriPhone).identifier, .islamicUmmAlQura)
        XCTAssertEqual(YearCalendar.gregorian.calendar(hijriPhone).identifier, .gregorian)
        // A Gregorian phone's Hijri calendar falls back to Umm al-Qura.
        XCTAssertEqual(YearCalendar.hijri.calendar(calendar).identifier, .islamicUmmAlQura)
    }

    func testGregorianYearEndOnAHijriPhone() {
        let december = day(12, 10, hour: 12)
        let key = YearInReview.Key.default(on: december, phone: hijriPhone)
        XCTAssertEqual(key, YearInReview.Key(calendar: .gregorian, year: 2026))
        XCTAssertEqual(YearInReview.Key.inSeason(on: december, phone: hijriPhone), [key])
        let range = YearInReview.range(
            of: 2026,
            today: december,
            calendar: YearCalendar.gregorian.calendar(hijriPhone)
        )
        XCTAssertEqual(range.start, day(1, 1))
        XCTAssertEqual(range.end, day(12, 11))
    }

    func testHijriYearEndOnAHijriPhone() {
        // Dhu al-Hijjah 1448 (May 2027): the Hijri year is ending.
        let dhuAlHijjah = hijriDay(12, 10, year: 1448)
        XCTAssertEqual(
            YearInReview.Key.default(on: dhuAlHijjah, phone: hijriPhone),
            YearInReview.Key(calendar: .hijri, year: 1448)
        )
        XCTAssertEqual(
            YearInReview.Key.inSeason(on: dhuAlHijjah, phone: hijriPhone),
            [YearInReview.Key(calendar: .hijri, year: 1448)]
        )
        // Muharram 1449: last Hijri year is still offered.
        XCTAssertEqual(
            YearInReview.Key.default(on: hijriDay(1, 5, year: 1449), phone: hijriPhone),
            YearInReview.Key(calendar: .hijri, year: 1448)
        )
        // Neither year is ending in Ramadan (February 2027).
        XCTAssertTrue(YearInReview.Key.inSeason(on: hijriDay(9, 10, year: 1448), phone: hijriPhone).isEmpty)
        // A Gregorian phone never gets the Hijri card.
        XCTAssertTrue(YearInReview.Key.inSeason(on: dhuAlHijjah, phone: calendar).isEmpty)
    }

    func testHijriReviewCoversTheHijriYear() throws {
        let hijri = YearCalendar.hijri.calendar(hijriPhone)
        let today = hijriDay(12, 20, year: 1448)
        var days = [
            // The day before 1 Muharram 1448 is left out.
            summary(hijriDay(12, 29, year: 1447), steps: 90_000),
            summary(hijriDay(1, 1, year: 1448), steps: 12_000),
            summary(hijriDay(9, 3, year: 1448), steps: 20_000),
            summary(hijriDay(9, 4, year: 1448), steps: 20_000)
        ]
        days.sort { $0.date < $1.date }
        let review = YearInReview.compute(
            year: 1448,
            days: days,
            sessions: [],
            kindStats: [:],
            nights: [:],
            stepGoal: 10_000,
            sleepGoalHours: 8,
            today: today,
            yearCalendar: .hijri,
            calendar: hijri
        )
        XCTAssertEqual(review.key, YearInReview.Key(calendar: .hijri, year: 1448))
        XCTAssertEqual(review.firstDay, hijriDay(1, 1, year: 1448))
        XCTAssertEqual(review.steps, 52_000)
        // The best month is Ramadan, starting on 1 Ramadan.
        XCTAssertEqual(review.bestMonth?.month, hijriDay(9, 1, year: 1448))
        XCTAssertTrue(review.contains(hijriDay(5, 1, year: 1448)))
        XCTAssertFalse(review.contains(hijriDay(12, 29, year: 1447)))
        XCTAssertEqual(YearCalendar.gregorian.yearName(2026), "2026")
        XCTAssertEqual(YearCalendar.hijri.yearName(1448), "1448 AH")
    }

    // MARK: Sleep and activity

    /// A night ending on `date` with `hours` asleep.
    private func night(_ date: Date, hours: Double) -> SleepNight {
        let start = date.addingTimeInterval(-60 * 60)
        return SleepNight(date: date, segments: [
            SleepSegment(start: start, end: start.addingTimeInterval(hours * 3600), stage: .core)
        ])
    }

    func testSleepIsLongerAfterDaysAtTheStepGoal() throws {
        let today = day(3, 21, hour: 12)
        var days: [HealthDaySummary] = []
        var nights: [Date: SleepNight] = [:]
        for date in 1...20 {
            let met = date % 2 == 0
            days.append(summary(day(3, date), steps: met ? 12_000 : 4_000))
            // The night after a met day is 8 h, otherwise 7 h 30 m.
            nights[day(3, date + 1)] = night(day(3, date + 1), hours: met ? 8 : 7.5)
        }
        let insights = SleepActivityInsights.compute(
            nights: nights,
            days: days,
            sessions: [],
            stepGoal: 10_000,
            sleepGoalHours: 9,
            today: today,
            calendar: calendar
        )
        let insight = try XCTUnwrap(insights.first { $0.kind == .sleepAfterStepGoal })
        XCTAssertEqual(insight.difference, 30, accuracy: 0.5)
        XCTAssertEqual(insight.goalCount, 10)
        XCTAssertEqual(insight.otherCount, 10)
    }

    func testNoInsightWithTooFewNights() {
        let days = (1...4).map { summary(day(3, $0), steps: $0 % 2 == 0 ? 12_000 : 3_000) }
        let nights = Dictionary(uniqueKeysWithValues: (2...5).map { (day(3, $0), night(day(3, $0), hours: Double($0))) })
        let insights = SleepActivityInsights.compute(
            nights: nights,
            days: days,
            sessions: [],
            stepGoal: 10_000,
            sleepGoalHours: 8,
            today: day(3, 21),
            calendar: calendar
        )
        XCTAssertTrue(insights.isEmpty)
    }

    func testRunsAreFasterAfterNightsAtTheSleepGoal() throws {
        var nights: [Date: SleepNight] = [:]
        var sessions: [HealthActivitySession] = []
        for date in 1...12 {
            let rested = date % 2 == 0
            nights[day(3, date)] = night(day(3, date), hours: rested ? 8.5 : 6)
            sessions.append(session(.run, start: day(3, date, hour: 18), minutes: 30, speedKmh: rested ? 11 : 10))
        }
        let insights = SleepActivityInsights.compute(
            nights: nights,
            days: [],
            sessions: sessions,
            stepGoal: 10_000,
            sleepGoalHours: 8,
            today: day(3, 21),
            calendar: calendar
        )
        let insight = try XCTUnwrap(insights.first { $0.kind == .speedAfterSleepGoal })
        XCTAssertEqual(insight.relative, 0.1, accuracy: 0.001)
    }
}
