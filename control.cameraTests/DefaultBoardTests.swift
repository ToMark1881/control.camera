//
//  DefaultBoardTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

final class DefaultBoardTests: XCTestCase {

    /// A misspelled type becomes an empty slot, and a repeated slot replaces
    /// the control before it, both without an error
    func testDefaultBoardIsValid() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "DefaultControlArrangement", withExtension: "json"))
        let board = try JSONDecoder().decode([ControlArrangement].self, from: Data(contentsOf: url))

        XCTAssertFalse(board.contains(where: { $0.type == .empty || $0.type.isDockControl }))
        XCTAssertTrue(board.allSatisfy({ (0..<15).contains($0.index) && (0..<3).contains($0.page) }))
        XCTAssertEqual(Set(board.map(\.type)).count, board.count)
        XCTAssertEqual(Set(board.map({ $0.page * 15 + $0.index })).count, board.count)
    }

    func testFirstPageHasNoProControls() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "DefaultControlArrangement", withExtension: "json"))
        let board = try JSONDecoder().decode([ControlArrangement].self, from: Data(contentsOf: url))

        XCTAssertFalse(board.contains(where: { $0.page == 0 && $0.type.isProControl }))
    }

}
