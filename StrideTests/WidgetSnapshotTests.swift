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

    func testModesForFocus() {
        let snapshot = WidgetSnapshot.placeholder
        XCTAssertEqual(snapshot.modes(forFocus: "all").count, 3)
        XCTAssertEqual(snapshot.modes(forFocus: nil).count, 3)
        XCTAssertEqual(snapshot.primaryMode(forFocus: "run")?.tabRaw, "run")
        XCTAssertEqual(snapshot.modes(forFocus: "missing").count, 3)
    }

    func testLegacyModeDecodingFillsDefaults() throws {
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
        XCTAssertEqual(mode.shortValue, "1,000")
        XCTAssertTrue(mode.goalMet)
        XCTAssertTrue(mode.week.isEmpty)
    }
}

extension WidgetSnapshot {
    /// Test helper mirroring the widget placeholder shape.
    static var placeholder: WidgetSnapshot {
        WidgetSnapshot(
            updatedAt: .now,
            usesMetric: true,
            enabledTabRaws: ["stepper", "run", "energy"],
            modes: [
                WidgetModeProgress(
                    tabRaw: "stepper",
                    title: "Steps",
                    symbol: "shoeprints.fill",
                    valueText: "6,420 of 10,000",
                    shortValue: "6,420",
                    progress: 0.64,
                    colorName: "steps",
                    goalMet: false,
                    week: []
                ),
                WidgetModeProgress(
                    tabRaw: "run",
                    title: "Running",
                    symbol: "figure.run",
                    valueText: "2.1 of 3 km",
                    shortValue: "2.1",
                    progress: 0.7,
                    colorName: "run",
                    goalMet: false,
                    week: []
                ),
                WidgetModeProgress(
                    tabRaw: "energy",
                    title: "Energy",
                    symbol: "flame.fill",
                    valueText: "320 of 400",
                    shortValue: "320",
                    progress: 0.8,
                    colorName: "energy",
                    goalMet: false,
                    week: []
                )
            ]
        )
    }
}
