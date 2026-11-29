import XCTest
@testable import Stride

final class CelebrationKeyTests: XCTestCase {
    func testDailyKeyFormat() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let day = cal.date(from: DateComponents(year: 2026, month: 11, day: 22))!
        let key = AppSettings.celebrationKey(tab: .stepper, period: .daily, anchor: day)
        XCTAssertEqual(key, "celebrated.stepper.daily.2026-11-22")
    }

    func testMonthlyKeyFormat() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let day = cal.date(from: DateComponents(year: 2026, month: 11, day: 15))!
        let key = AppSettings.celebrationKey(tab: .run, period: .monthly, anchor: day)
        XCTAssertEqual(key, "celebrated.run.monthly.2026-11")
    }

    func testDefaultEnabledIsSteps() {
        XCTAssertEqual(ActivityTab.defaultEnabled, [.stepper])
        XCTAssertEqual(ActivityTab.legacyDefaultEnabled, [.run])
    }
}
