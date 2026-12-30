import XCTest
@testable import Stride

/// Race events, the training plan and its reminders.
final class TrainingPlanTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        calendar.firstWeekday = 1
        return calendar
    }

    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private var now: Date { day(2026, 12, 23, hour: 10) }
    private var raceDay: Date { day(2027, 2, 6, hour: 12) }

    private func plan(weekly: Double = 20_000, long: Double = 10_000, start: Date? = nil) -> TrainingPlan {
        TrainingPlan(baseWeeklyMeters: weekly, baseLongRunMeters: long, startDate: start ?? now, runDays: [1, 3, 6], longRunDay: 6)
    }

    private func race(_ plan: TrainingPlan?, reminders: RaceReminderSettings? = .init()) -> RaceGoal {
        var race = RaceGoal(date: raceDay, distance: .marathon, createdAt: now)
        race.eventID = "riyadh-2027"
        race.plan = plan
        race.reminders = reminders
        return race
    }

    // MARK: Saving

    func testRaceSavedBeforePlansStillLoads() throws {
        let old = #"{"name":"My race","date":792000000,"distance":"half","createdAt":790000000}"#
        let race = try JSONDecoder().decode(RaceGoal.self, from: Data(old.utf8))
        XCTAssertEqual(race.name, "My race")
        XCTAssertNil(race.plan)
        XCTAssertNil(race.eventID)
        XCTAssertEqual(race.icon, RaceEvent.defaultIcon)
    }

    func testPlanAndRemindersSurviveEncoding() throws {
        let saved = race(plan())
        XCTAssertEqual(try JSONDecoder().decode(RaceGoal.self, from: JSONEncoder().encode(saved)), saved)
    }

    // MARK: Events

    func testRiyadhIsOnSaturdaySixthOfFebruary() throws {
        let event = try XCTUnwrap(RaceEvent.event(id: "riyadh-2027"))
        let date = event.date(timeZone: calendar.timeZone)
        XCTAssertEqual(calendar.dateComponents([.year, .month, .day, .weekday], from: date),
                       DateComponents(year: 2027, month: 2, day: 6, weekday: 7))
        XCTAssertEqual(event.daysToGo(now: now, calendar: calendar), 45)
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = calendar.timeZone
        XCTAssertEqual(event.daysToGo(now: now, calendar: hijri), 45)
    }

    func testEventIDsAreUnique() {
        XCTAssertEqual(Set(RaceEvent.all.map(\.id)).count, RaceEvent.all.count)
    }

    func testBannerFollowsRegionDismissalAndDate() {
        XCTAssertEqual(RaceEvent.forBanner(region: "SA", dismissed: [], now: now)?.id, "riyadh-2027")
        XCTAssertNil(RaceEvent.forBanner(region: "US", dismissed: [], now: now))
        XCTAssertNil(RaceEvent.forBanner(region: "SA", dismissed: ["riyadh-2027"], now: now))
        XCTAssertNil(RaceEvent.forBanner(region: "SA", dismissed: [], now: day(2027, 2, 8)))
    }

    // MARK: Plan

    func testStagesUpToRiyadh() {
        let weeks = plan().weeks(raceDate: raceDay, raceMeters: 42_195, calendar: calendar)
        XCTAssertEqual(weeks.map(\.start).first, day(2026, 12, 20))
        XCTAssertEqual(weeks.map(\.stage), [.build, .build, .build, .peak, .taper, .taper, .raceWeek])
        XCTAssertEqual(weeks.last?.start, day(2027, 1, 31))
        XCTAssertEqual(weeks.last?.longRunMeters, 0)
    }

    func testSundayRaceHasAFullRaceWeekBeforeIt() {
        let weeks = plan().weeks(raceDate: day(2027, 2, 7, hour: 12), raceMeters: 42_195, calendar: calendar)
        XCTAssertEqual(weeks.last?.start, day(2027, 1, 31))
        XCTAssertEqual(weeks.last?.stage, .raceWeek)
        XCTAssertEqual(weeks.filter { $0.stage == .raceWeek }.count, 1)
        XCTAssertEqual(weeks.filter { $0.stage == .taper }.count, 2)
    }

    func testDistanceGrowsGentlyAndPeaksBeforeTheTaper() {
        let weeks = plan(start: day(2026, 9, 1)).weeks(raceDate: raceDay, raceMeters: 42_195, calendar: calendar)
        var highest = 20_000.0
        for week in weeks {
            // Half a kilometre of rounding either way.
            XCTAssertLessThanOrEqual(week.targetMeters, highest * 1.1 + 1_000)
            XCTAssertLessThanOrEqual(week.longRunMeters, 32_000)
            highest = max(highest, week.targetMeters)
        }
        // A long plan can reach its most before peak week, then holds there.
        XCTAssertEqual(weeks.first { $0.stage == .peak }?.targetMeters, weeks.map(\.targetMeters).max())
    }

    func testStrongRunnersKeepTheirDistance() {
        let weeks = plan(weekly: 80_000, long: 34_000).weeks(raceDate: raceDay, raceMeters: 42_195, calendar: calendar)
        XCTAssertEqual(weeks.first?.targetMeters, 80_000)
        XCTAssertEqual(weeks[3].targetMeters, 80_000)
    }

    func testStartsFromTheLastFourFullWeeksWithJogs() {
        let weeks = (0..<6).map { index in
            var week = TrainingWeek(start: calendar.date(byAdding: .day, value: 7 * index, to: day(2026, 11, 15))!)
            week.trainingMeters = Double(index) * 10_000
            week.longestTrainingMeters = Double(index) * 5_000
            return week
        }
        // The last one is this week, still going, so it doesn't count.
        let plan = TrainingPlan.starting(from: weeks, runDays: [1], longRunDay: 1, now: now, calendar: calendar)
        XCTAssertEqual(plan.baseWeeklyMeters, 25_000)
        XCTAssertEqual(plan.baseLongRunMeters, 20_000)
        let empty = TrainingPlan.starting(from: [], runDays: [1], longRunDay: 1, now: now, calendar: calendar)
        XCTAssertEqual(empty.baseWeeklyMeters, TrainingPlan.minBaseWeeklyMeters)
    }

    func testBeginnersArePointedToAShorterRace() {
        let beginner = plan(weekly: 6_000, long: 3_000)
        XCTAssertFalse(beginner.isEnoughTime(raceDate: raceDay, raceMeters: 42_195, calendar: calendar))
        XCTAssertEqual(beginner.suggestedDistance(from: [.marathon, .half, .tenK, .fiveK], raceDate: raceDay, calendar: calendar), .fiveK)
        XCTAssertEqual(plan(weekly: 45_000, long: 24_000)
            .suggestedDistance(from: [.fiveK, .tenK, .half, .marathon], raceDate: raceDay, calendar: calendar), .marathon)
    }

    func testDefaultDaysFollowTheWeekend() {
        var saudi = Calendar(identifier: .gregorian)
        saudi.locale = Locale(identifier: "ar_SA")
        XCTAssertEqual(TrainingPlan.defaultLongRunDay(now: now, calendar: saudi), 6)
        var american = Calendar(identifier: .gregorian)
        american.locale = Locale(identifier: "en_US")
        XCTAssertEqual(TrainingPlan.defaultLongRunDay(now: now, calendar: american), 7)
        for day in 1...7 {
            let days = TrainingPlan.defaultRunDays(longRunDay: day)
            XCTAssertEqual(Set(days).count, 3)
            XCTAssertTrue(days.contains(day) && days.allSatisfy { (1...7).contains($0) })
        }
    }

    // MARK: Weekly running

    func testJogsCountForThePlanButNotTheRunningChart() {
        func session(_ kind: ActivityKind, _ meters: Double) -> HealthActivitySession {
            HealthActivitySession(id: UUID(), kind: kind, start: day(2026, 12, 21, hour: 8), duration: 1800,
                                  distanceMeters: meters, calories: 0, steps: 0, source: .workout, samples: [])
        }
        let week = TrainingWeeks.compute(
            sessions: [session(.run, 5_000), session(.jog, 8_000), session(.walk, 3_000)],
            now: now, calendar: calendar
        ).last
        XCTAssertEqual(week?.meters, 5_000)
        XCTAssertEqual(week?.runs, 1)
        XCTAssertEqual(week?.trainingMeters, 13_000)
        XCTAssertEqual(week?.longestTrainingMeters, 8_000)
        XCTAssertEqual(week?.trainingSessions, 2)
    }

    // MARK: Reminders

    func testRemindersFollowThePlan() {
        let reminders = RaceReminders.schedule(for: race(plan()), metric: true, now: now, calendar: calendar)
        XCTAssertTrue(reminders.allSatisfy { $0.date > now })
        XCTAssertEqual(reminders.map(\.date), reminders.map(\.date).sorted())
        XCTAssertEqual(Set(reminders.map(\.id)).count, reminders.count)
        // Friday 25 December at 5 pm is the first run left this week.
        XCTAssertEqual(reminders.first?.date, day(2026, 12, 25, hour: 17))
        XCTAssertEqual(reminders.filter { $0.id.hasPrefix("race.stage") }.map(\.date),
                       [day(2027, 1, 10, hour: 9), day(2027, 1, 17, hour: 9), day(2027, 1, 31, hour: 9)])
        XCTAssertEqual(reminders.suffix(2).map(\.date), [day(2027, 2, 5, hour: 18), day(2027, 2, 6, hour: 5)])
        // The day before the race is a run day here, and it's left free.
        XCTAssertFalse(reminders.contains { $0.id.hasPrefix("race.run") && $0.date > day(2027, 2, 5) })
    }

    func testLongPlansStayUnderTheSystemLimit() {
        var daily = plan(start: day(2026, 7, 1))
        daily.runDays = Array(1...7)
        let reminders = RaceReminders.schedule(for: race(daily), metric: true, now: day(2026, 7, 1), calendar: calendar)
        XCTAssertEqual(reminders.count, RaceReminders.limit)
        XCTAssertEqual(reminders.last?.id, "race.morning")
    }

    func testNoRemindersWhenOffOrFinished() {
        XCTAssertTrue(RaceReminders.schedule(for: race(plan(), reminders: nil), metric: true, now: now, calendar: calendar).isEmpty)
        XCTAssertTrue(RaceReminders.schedule(for: race(plan()), metric: true, now: day(2027, 2, 7), calendar: calendar).isEmpty)
        // With no plan, only race day is left.
        XCTAssertEqual(RaceReminders.schedule(for: race(nil), metric: true, now: now, calendar: calendar).count, 2)
    }
}
