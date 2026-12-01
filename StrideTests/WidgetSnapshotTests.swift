import XCTest
@testable import Stride

final class WidgetSnapshotTests: XCTestCase {
    func testParseDeepLinkTab() {
        XCTAssertEqual(
            RunCheckURL.parseTabRaw(URL(string: "runcheck://tab/stepper")!),
            "stepper"
        )
        XCTAssertEqual(
            RunCheckURL.parseTabRaw(URL(string: "runcheck://tab/summary")!),
            "summary"
        )
        XCTAssertEqual(
            RunCheckURL.parseTabRaw(URL(string: "runcheck://summary")!),
            "summary"
        )
        XCTAssertNil(RunCheckURL.parseTabRaw(URL(string: "https://example.com")!))
    }

    func testWidgetURL() {
        XCTAssertEqual(
            RunCheckURL.widgetURL(tabRaw: "run").absoluteString,
            "runcheck://tab/run"
        )
        XCTAssertEqual(
            RunCheckURL.widgetURL(tabRaw: nil).absoluteString,
            "runcheck://tab/summary"
        )
    }

    func testWidgetURLCarriesPeriod() {
        let url = RunCheckURL.widgetURL(tabRaw: "stepper", periodRaw: "weekly")
        XCTAssertEqual(url.absoluteString, "runcheck://tab/stepper?period=weekly")
        XCTAssertEqual(RunCheckURL.parseTabRaw(url), "stepper")
        XCTAssertEqual(RunCheckURL.parsePeriodRaw(url), "weekly")
        XCTAssertNil(RunCheckURL.parsePeriodRaw(URL(string: "runcheck://tab/stepper")!))
    }

    func testWidgetPeriodMapsToStatsPeriod() {
        XCTAssertEqual(StatsPeriod(widgetPeriodRaw: "daily"), .daily)
        XCTAssertEqual(StatsPeriod(widgetPeriodRaw: "weekly"), .week)
        XCTAssertEqual(StatsPeriod(widgetPeriodRaw: "monthly"), .month)
        XCTAssertNil(StatsPeriod(widgetPeriodRaw: nil))
        XCTAssertNil(StatsPeriod(widgetPeriodRaw: "yearly"))
    }

    @MainActor
    func testOpenURLSelectsCurrentPeriod() {
        let model = AppModel()
        model.selection.period = .daily
        model.selection.weekOffset = -2
        model.handleOpenURL(URL(string: "runcheck://tab/summary?period=monthly")!)
        XCTAssertEqual(model.selection.period, .month)
        XCTAssertEqual(model.selection.weekOffset, 0)
        XCTAssertEqual(model.pendingOpenTabRaw, "summary")

        model.handleOpenURL(URL(string: "runcheck://tab/summary")!)
        XCTAssertEqual(model.selection.period, .month, "old links keep the current period")
    }

    func testModesForSelectedTabsPreserveOrder() {
        let snapshot = sampleSnapshot
        let selected = snapshot.modes(selectedTabRaws: ["energy", "stepper"])
        XCTAssertEqual(selected.map(\.tabRaw), ["stepper", "energy"])
    }

    func testLegacyModeDecodingFillsPeriodStats() throws {
        let json = """
        {
          "tabRaw": "stepper",
          "title": "Steps",
          "symbol": "shoeprints.fill",
          "valueText": "1,000 of 10,000",
          "progress": 1.2,
          "colorName": "steps"
        }
        """.data(using: .utf8)!
        let mode = try JSONDecoder().decode(WidgetModeProgress.self, from: json)
        XCTAssertEqual(mode.daily.shortValue, "1,000")
        XCTAssertTrue(mode.daily.goalMet)
        XCTAssertEqual(mode.weekly.progress, 0)
        XCTAssertTrue(mode.week.isEmpty)
    }

    func testPeriodStatsSelection() {
        let mode = sampleSnapshot.modes[0]
        XCTAssertEqual(mode.stats(forPeriodRaw: "daily").shortValue, "6,420")
        XCTAssertEqual(mode.stats(forPeriodRaw: "weekly").shortValue, "42,000")
        XCTAssertEqual(mode.stats(forPeriodRaw: "monthly").shortValue, "180,000")
    }

    private var sampleSnapshot: WidgetSnapshot {
        WidgetSnapshot(
            updatedAt: .now,
            usesMetric: true,
            enabledTabRaws: ["stepper", "run", "energy"],
            modes: [
                WidgetModeProgress(
                    tabRaw: "stepper",
                    title: "Steps",
                    symbol: "shoeprints.fill",
                    colorName: "steps",
                    daily: .init(valueText: "6,420 of 10,000", shortValue: "6,420", progress: 0.64, goalMet: false),
                    weekly: .init(valueText: "42,000 of 70,000", shortValue: "42,000", progress: 0.6, goalMet: false),
                    monthly: .init(valueText: "180,000 of 300,000", shortValue: "180,000", progress: 0.6, goalMet: false),
                    week: []
                ),
                WidgetModeProgress(
                    tabRaw: "run",
                    title: "Running",
                    symbol: "figure.run",
                    colorName: "run",
                    daily: .init(valueText: "2.1 of 3 km", shortValue: "2.1", progress: 0.7, goalMet: false),
                    weekly: .empty,
                    monthly: .empty,
                    week: []
                ),
                WidgetModeProgress(
                    tabRaw: "energy",
                    title: "Energy",
                    symbol: "flame.fill",
                    colorName: "energy",
                    daily: .init(valueText: "320 of 400", shortValue: "320", progress: 0.8, goalMet: false),
                    weekly: .empty,
                    monthly: .empty,
                    week: []
                )
            ]
        )
    }
}
