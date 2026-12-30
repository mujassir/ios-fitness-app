import AppIntents
import SwiftUI
import XCTest
@testable import Stride

final class RunCheckIntentsTests: XCTestCase {
    private func ring(progress: Double, detail: String = "6,240 of 10,000") -> SummaryRings.Ring {
        SummaryRings.Ring(
            id: .stepper,
            title: "Steps",
            symbol: "shoeprints.fill",
            color: .green,
            progress: progress,
            detail: detail,
            value: "6,240",
            hasValue: true
        )
    }

    func testPercentRoundsAndNeverGoesNegative() {
        XCTAssertEqual(RunCheckIntentAnswer.percent(0.624), 62)
        XCTAssertEqual(RunCheckIntentAnswer.percent(0.625), 63)
        XCTAssertEqual(RunCheckIntentAnswer.percent(1.5), 150, "going past the goal shows past 100%")
        XCTAssertEqual(RunCheckIntentAnswer.percent(-0.2), 0)
    }

    func testSentenceWithGoal() {
        let answer = RunCheckIntentAnswer(ring: ring(progress: 0.624), hasGoal: true)
        XCTAssertEqual(answer.percent, 62)
        XCTAssertEqual(answer.sentence(period: .today), "Steps today: 6,240 of 10,000, 62% of your goal.")
    }

    func testSentenceWithoutGoal() {
        let answer = RunCheckIntentAnswer(ring: ring(progress: 0, detail: "3.2 km"), hasGoal: false)
        XCTAssertNil(answer.percent)
        XCTAssertEqual(answer.sentence(period: .week), "Steps this week: 3.2 km. No goal set.")
    }

    func testPeriodsMatchGoalsAndWidgetLinks() {
        XCTAssertEqual(RunCheckIntentPeriod.today.goalPeriod, .daily)
        XCTAssertEqual(RunCheckIntentPeriod.week.goalPeriod, .weekly)
        XCTAssertEqual(RunCheckIntentPeriod.month.goalPeriod, .monthly)
        for period in RunCheckIntentPeriod.allCases {
            XCTAssertNotNil(StatsPeriod(widgetPeriodRaw: period.widgetRaw))
        }
    }

    func testGoalsAndActivitiesMapToTabs() {
        XCTAssertEqual(RunCheckIntentGoal.steps.tab, .stepper)
        XCTAssertEqual(RunCheckIntentGoal.energy.tab, .energy)
        for activity in RunCheckIntentActivity.allCases {
            XCTAssertEqual(activity.tab.focus, .kind(activity.kind))
        }
    }

    func testEveryTabDeepLinksToAKnownTab() {
        for tab in RunCheckIntentTab.allCases {
            let raw = tab.deepLinkRaw
            XCTAssertTrue(raw == "summary" || ActivityTab(rawValue: raw) != nil, raw)
        }
    }

    /// The test host has never been given Health access, so a Health intent
    /// must ask to open RunCheck rather than answer with zero steps.
    @MainActor
    func testStepsIntentWithoutHealthAccessAsksToOpenApp() async {
        do {
            _ = try await StepsTodayIntent().perform()
            XCTFail("expected the intent to ask to continue in RunCheck")
        } catch let error as AppIntentError {
            XCTAssertFalse(String(describing: error).isEmpty)
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    @MainActor
    func testOpenTabIntentUsesWidgetDeepLink() async throws {
        let intent = OpenRunCheckTabIntent(tab: .walk, period: .week)
        _ = try await intent.perform()
        XCTAssertEqual(AppModel.shared.pendingOpenTabRaw, "walk")
        XCTAssertEqual(AppModel.shared.selection.period, .week)
        AppModel.shared.pendingOpenTabRaw = nil
    }
}
