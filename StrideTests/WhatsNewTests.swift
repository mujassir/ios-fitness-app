import XCTest
@testable import Stride

final class WhatsNewTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "WhatsNewTests"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testNewInstallNeverSeesItAndIsRemembered() {
        XCTAssertFalse(WhatsNew.shouldShow(existingUser: false, version: "1.3.0", defaults: defaults))
        XCTAssertEqual(defaults.string(forKey: WhatsNew.lastSeenKey), "1.3.0")
    }

    func testUpdateFromBeforeTrackingShowsOnce() {
        XCTAssertTrue(WhatsNew.shouldShow(existingUser: true, version: "1.3.0", defaults: defaults))
        WhatsNew.markSeen(version: "1.3.0", defaults: defaults)
        XCTAssertFalse(WhatsNew.shouldShow(existingUser: true, version: "1.3.0", defaults: defaults))
    }

    func testNotMarkedSeenUntilDismissed() {
        XCTAssertTrue(WhatsNew.shouldShow(existingUser: true, version: "1.3.0", defaults: defaults))
        XCTAssertTrue(WhatsNew.shouldShow(existingUser: true, version: "1.3.0", defaults: defaults))
    }

    func testVersionWithoutFeaturesIsSkippedQuietly() {
        defaults.set("1.3.0", forKey: WhatsNew.lastSeenKey)
        XCTAssertFalse(WhatsNew.shouldShow(existingUser: true, version: "9.9.9", defaults: defaults))
        XCTAssertEqual(defaults.string(forKey: WhatsNew.lastSeenKey), "9.9.9")
    }

    func testVersionsAreNewestFirst() {
        XCTAssertEqual(WhatsNew.versions.first, "1.5.5")
        XCTAssertEqual(Array(WhatsNew.versions.prefix(3)), ["1.5.5", "1.5.1", "1.5.0"])
        XCTAssertEqual(WhatsNew.versions.last, "1.3.0")
    }

    func testThisVersionHasFeatures() {
        XCTAssertFalse(WhatsNew.currentFeatures.isEmpty, "Add What's New for \(WhatsNew.currentVersion)")
    }
}
