import SwiftUI
import XCTest
@testable import DesignAccessiblyKit

/// Where the pages split, with the sizes measured on the iPhone Duo and iPhone 18 Pro simulators.
@MainActor
final class LayoutTests: XCTestCase {
    private func layout(_ w: CGFloat, leading: CGFloat = 0, trailing: CGFloat = 0, mirrored: Bool = false) -> LayoutInfo {
        LayoutInfo(content: CGSize(width: w, height: 600),
                   insets: EdgeInsets(top: 0, leading: leading, bottom: 34, trailing: trailing), mirrored: mirrored)
    }

    func testThePagesSplitOnTheFold() {
        XCTAssertEqual(layout(867, trailing: 84), { var l = LayoutInfo(); l.spread = true; l.firstPageWidth = 475; return l }())
        // Mirrored, the first page is on the right of the fold; with the clock on the left, the fold is nearer.
        XCTAssertEqual(layout(867, trailing: 84, mirrored: true).firstPageWidth, 392)
        XCTAssertEqual(layout(867, leading: 84).firstPageWidth, 391)
    }

    func testOnlyWideContentIsASpread() {
        for w in [382, 402, 669] as [CGFloat] { XCTAssertFalse(layout(w).spread) }
    }

    func testRoomAboveThePage() {
        typealias Page = PageSpread<EmptyView, EmptyView>
        XCTAssertEqual(Page.topRoom(under: 0), 28) // a tab on the Duo, bars at the side
        XCTAssertEqual(Page.topRoom(under: 24), 8) // a lesson there
        XCTAssertEqual(Page.topRoom(under: 116), 8) // below a navigation bar
    }
}
