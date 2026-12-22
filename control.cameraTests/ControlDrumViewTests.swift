//
//  ControlDrumViewTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

/// The view is not in a window, so the display link does not run and
/// only the finger moves the drum
final class ControlDrumViewTests: XCTestCase {

    private var drumView: ControlDrumView!
    private var reportedRows = [Int]()
    private var selectionEndsCount = 0

    override func setUp() {
        super.setUp()

        reportedRows = []
        selectionEndsCount = 0

        // The size of the control image: one line is `lineSpacing` points
        drumView = ControlDrumView(frame: CGRect(x: 0.0, y: 0.0, width: 114.0, height: 114.0))
        drumView.rowsCount = 5
        drumView.lineSpacing = 10.0
        drumView.select(row: 2)
        drumView.onRowChange = { [unowned self] in self.reportedRows.append($0) }
        drumView.onSelectionEnd = { [unowned self] in self.selectionEndsCount += 1 }
    }

    func testStartOfTheDragDoesNotMoveTheValue() {
        drumView.beginDrag(with: 9.0)

        XCTAssertEqual(drumView.row, 2)
        XCTAssertEqual(reportedRows, [])
    }

    func testOneLineIsOneValue() {
        drumView.beginDrag(with: 0.0)
        drumView.drag(to: 10.0)
        XCTAssertEqual(drumView.row, 3)

        drumView.drag(to: -10.0)
        XCTAssertEqual(drumView.row, 1)
        XCTAssertEqual(reportedRows, [3, 1])
    }

    func testInvertedDirection() {
        drumView.isDirectionInverted = true
        drumView.beginDrag(with: 0.0)
        drumView.drag(to: -10.0)

        XCTAssertEqual(drumView.row, 3)
    }

    func testFingerBetweenLinesDoesNotFlickerTheValue() {
        drumView.beginDrag(with: 0.0)
        [5.2, 4.8, 5.2, 4.8].forEach({ drumView.drag(to: $0) })

        XCTAssertEqual(reportedRows, [])
    }

    func testDrumStopsAtTheEndsOfTheScale() {
        drumView.beginDrag(with: 0.0)
        drumView.drag(to: 500.0)
        XCTAssertEqual(drumView.row, 4)

        drumView.drag(to: -500.0)
        XCTAssertEqual(drumView.row, 0)
    }

    func testReleaseEndsTheSelectionOnce() {
        drumView.beginDrag(with: 0.0)
        drumView.drag(to: 10.0)
        XCTAssertEqual(selectionEndsCount, 0)

        drumView.endDrag(with: 0.0)
        drumView.touchUp()
        XCTAssertEqual(selectionEndsCount, 1)
    }

    func testTouchWithoutAMoveSelectsNothing() {
        drumView.touchDown()
        drumView.touchUp()

        XCTAssertEqual(reportedRows, [])
        XCTAssertEqual(selectionEndsCount, 0)
    }

    /// A PRO control gives its value back on the first line of the drag
    func testValueTakenBackEndsTheDrag() {
        drumView.onRowChange = { [unowned self] row in
            self.reportedRows.append(row)
            self.drumView.select(row: 2)
        }
        drumView.beginDrag(with: 0.0)
        drumView.drag(to: 10.0)
        drumView.drag(to: 20.0)
        drumView.endDrag(with: 500.0)

        XCTAssertEqual(drumView.row, 2)
        XCTAssertEqual(reportedRows, [3])
        XCTAssertEqual(selectionEndsCount, 0)
    }

    func testOutsideSelectionIsNotReported() {
        drumView.select(row: 4)

        XCTAssertEqual(drumView.row, 4)
        XCTAssertEqual(reportedRows, [])
    }

}
