import XCTest
@testable import Stride

final class GoalDefaultsTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "GoalDefaultsTests"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testDefaultsComeFrom4000Steps() {
        XCTAssertEqual(GoalDefaults.dailySteps, 4_000)
        XCTAssertEqual(GoalDefaults.dailyWalkKm, 3.0, accuracy: 0.001)
        XCTAssertEqual(GoalDefaults.dailyEnergyKcal(weightKilograms: 70), 160)
        XCTAssertEqual(GoalPeriod.weekly.dailyMultiplier, 5)
        XCTAssertEqual(GoalPeriod.monthly.dailyMultiplier, 20)
    }

    func testNewInstallGetsNoLegacyGoals() {
        AppSettings.migrateGoalDefaults(defaults, existingUser: false)
        XCTAssertNil(defaults.object(forKey: "dailyStepGoal"))
        XCTAssertNil(defaults.object(forKey: "runDailyGoalKm"))
        XCTAssertNil(defaults.dictionary(forKey: "periodGoals"))
        // Finishing onboarding later must not migrate.
        AppSettings.migrateGoalDefaults(defaults, existingUser: true)
        XCTAssertNil(defaults.object(forKey: "dailyStepGoal"))
    }

    func testExistingUserKeepsOldDefaultsButNotOverChoices() {
        defaults.set(8_000, forKey: "dailyStepGoal")
        defaults.set(["run.weekly": 25.0], forKey: "periodGoals")
        AppSettings.migrateGoalDefaults(defaults, existingUser: true)

        XCTAssertEqual(defaults.integer(forKey: "dailyStepGoal"), 8_000)
        XCTAssertEqual(defaults.double(forKey: "runDailyGoalKm"), 3)
        XCTAssertEqual(defaults.double(forKey: "jogDailyGoalKm"), 2)
        let periods = defaults.dictionary(forKey: "periodGoals") as? [String: Double]
        XCTAssertEqual(periods?["run.weekly"], 25)
        XCTAssertEqual(periods?["steps.weekly"], 70_000)
        XCTAssertEqual(periods?["energy.daily"], 400)
    }
}

final class GoalSuggestionsTests: XCTestCase {
    func testStartingDistanceUsesTypicalActiveDayForDaily() {
        // Two 5 km runs in 30 days.
        var meters = Array(repeating: 0.0, count: 30)
        meters[3] = 5_000
        meters[10] = 5_000
        XCTAssertEqual(GoalSuggestions.startingDistanceKm(dailyMeters: meters, period: .daily), 5)
        // 10 km over 30 days ≈ 2.3 km a week → snapped to 2.
        XCTAssertEqual(GoalSuggestions.startingDistanceKm(dailyMeters: meters, period: .weekly), 2)
        XCTAssertEqual(GoalSuggestions.startingDistanceKm(dailyMeters: meters, period: .monthly), 10)
    }

    func testNoHistoryGivesNoStartingDistance() {
        XCTAssertNil(GoalSuggestions.startingDistanceKm(dailyMeters: Array(repeating: 0, count: 30), period: .daily))
    }

    func testRaiseNeedsTenOfFourteenDays() {
        let nine = Array(repeating: 1.2, count: 9) + Array(repeating: 0.5, count: 5)
        let ten = Array(repeating: 1.0, count: 10) + Array(repeating: 0.5, count: 4)
        XCTAssertFalse(GoalSuggestions.shouldRaise(dailyProgress: nine))
        XCTAssertTrue(GoalSuggestions.shouldRaise(dailyProgress: ten))
    }

    func testRaisedGoalIsAboutTenPercentOnTheStep() {
        XCTAssertEqual(GoalSuggestions.raised(4_000, increment: 500, upperBound: 40_000), 4_500)
        XCTAssertEqual(GoalSuggestions.raised(10_000, increment: 500, upperBound: 40_000), 11_000)
        XCTAssertEqual(GoalSuggestions.raised(160, increment: 25, upperBound: 3_000), 175)
        XCTAssertEqual(GoalSuggestions.raised(3, increment: 0.5, upperBound: 50), 3.5)
        XCTAssertNil(GoalSuggestions.raised(40_000, increment: 500, upperBound: 40_000))
    }
}
