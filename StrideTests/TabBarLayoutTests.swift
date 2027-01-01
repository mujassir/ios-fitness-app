import XCTest
@testable import Stride

final class TabBarLayoutTests: XCTestCase {
    /// The bar's inner width on a 375 pt iPhone, the narrowest without Display Zoom.
    private let narrowWidth: CGFloat = 333

    private func layout(width: CGFloat, tabs: Int, minItemWidth: CGFloat = 64) -> TabBarLayout {
        TabBarLayout(width: width, tabCount: tabs, minItemWidth: minItemWidth, pinnedWidth: 72)
    }

    func testFiveTabsFitWithoutScrolling() {
        let bar = layout(width: narrowWidth, tabs: 5)
        XCTAssertFalse(bar.scrolls)
        XCTAssertEqual(bar.itemWidth, narrowWidth / 5, accuracy: 0.01)
    }

    func testSixTabsScroll() {
        XCTAssertTrue(layout(width: narrowWidth, tabs: 6).scrolls)
    }

    func testScrollingTabsLeaveRoomForThePinnedOne() {
        let bar = layout(width: 351, tabs: 9)
        XCTAssertTrue(bar.scrolls)
        XCTAssertEqual(bar.itemWidth, (351 - 72) / TabBarLayout.visibleWhenScrolling, accuracy: 0.01)
    }

    func testScrollingTabsKeepTheirMinimumWidth() {
        XCTAssertEqual(layout(width: 278, tabs: 9).itemWidth, 64)
    }

    func testLargerTextScrollsSooner() {
        XCTAssertTrue(layout(width: narrowWidth, tabs: 5, minItemWidth: 90).scrolls)
    }

    func testSettingsTab() {
        XCTAssertEqual(AppTab.settings.symbol, "gearshape.fill")
        XCTAssertEqual(AppTab.settings.id, "settings")
    }
}
