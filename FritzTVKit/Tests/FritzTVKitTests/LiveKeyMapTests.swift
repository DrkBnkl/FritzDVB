import XCTest
@testable import FritzTVKit

final class LiveKeyMapTests: XCTestCase {
    func testObenUndUntenOeffnenListeUndUebersicht() {
        for timeshifted in [false, true] {
            XCTAssertEqual(LiveKeyMap.action(for: .up, timeshifted: timeshifted), .channelList)
            XCTAssertEqual(LiveKeyMap.action(for: .down, timeshifted: timeshifted), .programGuide)
        }
    }

    func testLinksRechtsWechselnImLiveBildDenSender() {
        XCTAssertEqual(LiveKeyMap.action(for: .left, timeshifted: false), .channelStep(-1))
        XCTAssertEqual(LiveKeyMap.action(for: .right, timeshifted: false), .channelStep(1))
    }

    func testLinksRechtsSpulenImTimeshift() {
        XCTAssertEqual(LiveKeyMap.action(for: .left, timeshifted: true), .seek(forward: false))
        XCTAssertEqual(LiveKeyMap.action(for: .right, timeshifted: true), .seek(forward: true))
    }

    func testZurueckFuehrtImTimeshiftZumLiveBild() {
        XCTAssertEqual(LiveKeyMap.backAction(timeshifted: true), .goLive)
        XCTAssertEqual(LiveKeyMap.backAction(timeshifted: false), .channelList)
    }
}
