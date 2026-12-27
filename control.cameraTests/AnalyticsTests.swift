//
//  AnalyticsTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

final class AnalyticsTests: XCTestCase {

    func testBuckets() {
        let bounds = [0, 3, 10]

        XCTAssertEqual(AnalyticsBucket.string(for: 0, bounds: bounds), "0")
        XCTAssertEqual(AnalyticsBucket.string(for: 1, bounds: bounds), "1-3")
        XCTAssertEqual(AnalyticsBucket.string(for: 3, bounds: bounds), "1-3")
        XCTAssertEqual(AnalyticsBucket.string(for: 10, bounds: bounds), "4-10")
        XCTAssertEqual(AnalyticsBucket.string(for: 11, bounds: bounds), "11+")
    }

    func testShootSummaryJoinsPhotosIntoOneEvent() {
        var summary = ShootSummary()
        summary.add(shot(format: "HEIC", trigger: .screen, controls: [.iso]))
        XCTAssertEqual(summary.parameters["photos"], "1")

        summary.add(shot(format: "HEIC", trigger: .button, controls: [.zoom]))
        summary.add(shot(format: "HEIC", trigger: .screen, controls: []))

        XCTAssertEqual(summary.photosCount, 3)
        XCTAssertEqual(summary.parameters, ["photos": "2-5",
                                            "preset": "off",
                                            "format": "HEIC",
                                            "lens": "wide",
                                            "trigger": "mixed",
                                            "control.iso": "true",
                                            "control.zoom": "true"])
    }

    func testEditSummaryHidesTheNameOfThePreset() throws {
        let film = try XCTUnwrap(CameraPreset.films.first)
        let own = CameraPreset(id: UUID(), name: "Secret", values: ["noise": .number(1)], updatedAt: Date())

        XCTAssertEqual(edit(destination: .convertedCopy(.jpeg), preset: own, controls: [.form]).parameters,
                       ["source": "raw",
                        "isShotWithControl": "true",
                        "destination": "copy.jpeg",
                        "preset": "own",
                        "control.form": "true"])
        XCTAssertEqual(edit(destination: .copy, preset: film, controls: []).parameters["preset"], "portrait400")
        XCTAssertEqual(edit(destination: .replacement, preset: nil, controls: []).parameters["preset"], "off")
    }

}

private extension AnalyticsTests {

    func edit(destination: PhotoSaveDestination, preset: CameraPreset?, controls: Set<ControlType>) -> EditSummary {
        return EditSummary(isRAW: true,
                           isLivePhoto: false,
                           isShotWithControl: true,
                           destination: destination,
                           preset: preset,
                           controls: controls)
    }

    func shot(format: String, trigger: ShootSummary.Trigger, controls: Set<ControlType>) -> ShootSummary.Shot {
        return .init(preset: "off", format: format, lens: "wide", trigger: trigger, controls: controls)
    }

}
