import XCTest
@testable import FritzTVKit

final class GridNavigationTests: XCTestCase {
    func testPositionFollowsRowLengths() {
        let grid = GridNavigation(rowLengths: [3, 3, 2])
        XCTAssertEqual(grid.count, 8)
        XCTAssertEqual(grid.position(of: 0)?.row, 0)
        XCTAssertEqual(grid.position(of: 4)?.row, 1)
        XCTAssertEqual(grid.position(of: 4)?.column, 1)
        XCTAssertEqual(grid.position(of: 7)?.row, 2)
        XCTAssertNil(grid.position(of: 8))
        XCTAssertNil(grid.position(of: -1))
    }

    func testRowChangeKeepsColumnAndClamps() {
        let grid = GridNavigation(rowLengths: [3, 3, 2])
        XCTAssertEqual(grid.index(from: 1, rowDelta: 1), 4)
        XCTAssertEqual(grid.index(from: 5, rowDelta: 1), 7)
        XCTAssertEqual(grid.index(from: 7, rowDelta: -1), 4)
    }

    func testRowChangeBeyondGridIsNil() {
        let grid = GridNavigation(rowLengths: [3, 2])
        XCTAssertNil(grid.index(from: 0, rowDelta: -1))
        XCTAssertNil(grid.index(from: 4, rowDelta: 1))
    }

    func testEmptyRowsAreDropped() {
        let grid = GridNavigation(rowLengths: [3, 0, 2])
        XCTAssertEqual(grid.rowLengths, [3, 2])
        XCTAssertEqual(grid.index(from: 2, rowDelta: 1), 4)
    }

    func testHorizontalStepIsClamped() {
        let grid = GridNavigation(rowLengths: [3, 2])
        XCTAssertEqual(grid.index(from: 0, step: -1), 0)
        XCTAssertEqual(grid.index(from: 4, step: 1), 4)
        XCTAssertEqual(grid.index(from: 2, step: 1), 3)
    }
}
