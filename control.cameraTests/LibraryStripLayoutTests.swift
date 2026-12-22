//
//  LibraryStripLayoutTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

final class LibraryStripLayoutTests: XCTestCase {

    private let width: CGFloat = 393.0
    private let pitch = LibraryStripLayout.Constants.pitch

    func testPhotoIsCenteredAtItsOffset() {
        for index in [0, 7, 40_000] {
            for expandedIndex in [nil, index] {
                let frame = LibraryStripLayout.frame(at: index, expandedIndex: expandedIndex, width: width)

                XCTAssertEqual(frame.midX - CGFloat(index) * pitch, width / 2.0, accuracy: 0.01)
            }
        }
    }

    func testWideThumbnailDoesNotOverlapNeighbours() {
        let frames = (9...11).map({ LibraryStripLayout.frame(at: $0, expandedIndex: 10, width: width) })

        XCTAssertGreaterThan(frames[1].minX, frames[0].maxX)
        XCTAssertGreaterThan(frames[2].minX, frames[1].maxX)
    }

    /// The indexes are counted, so nothing visible can be left out
    func testIndexesCoverEveryVisibleThumbnail() {
        let itemsCount = 200

        for position in stride(from: -1.0, through: 200.0, by: 0.37) {
            for expandedIndex in [nil, Int(position.rounded())] {
                let rect = CGRect(x: position * pitch, y: 0.0, width: width, height: 56.0)
                let indexes = LibraryStripLayout.indexes(in: rect, itemsCount: itemsCount, width: width)
                let visible = (0..<itemsCount).filter({
                    LibraryStripLayout.frame(at: $0, expandedIndex: expandedIndex, width: width).intersects(rect)
                })

                XCTAssertTrue(visible.allSatisfy(indexes.contains), "position \(position)")
            }
        }

        XCTAssertTrue(LibraryStripLayout.indexes(in: CGRect(x: 0, y: 0, width: width, height: 56.0),
                                                 itemsCount: 0,
                                                 width: width).isEmpty)
    }

}
