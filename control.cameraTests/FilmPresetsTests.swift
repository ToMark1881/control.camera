//
//  FilmPresetsTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

final class FilmPresetsTests: XCTestCase {

    func testEveryFilmCubeLoadsFromTheBundle() {
        let neutral = PipelineLook.neutral.lut.data

        for look in PipelineLook.allCases where look != .neutral {
            let lut = look.lut

            // A cube that fails to load falls back to the neutral one
            XCTAssertEqual(lut.dimension, 33, look.rawValue)
            XCTAssertNotEqual(lut.data, neutral, look.rawValue)
        }
    }

    func testBuiltInPresetsAreValid() {
        let presets = CameraPreset.films

        XCTAssertEqual(Set(presets.map(\.id)).count, presets.count)
        XCTAssertEqual(Set(presets.map(\.name)).count, presets.count)

        for preset in presets {
            XCTAssertLessThanOrEqual(preset.name.count, PresetConstants.maxNameLength, preset.name)
            XCTAssertNotEqual(preset.name, PresetConstants.virtualOffPresetName)

            guard case .string(let film)? = preset.values[PresetConstants.filmKey] else {
                return XCTFail("\(preset.name) has no film")
            }

            XCTAssertNotNil(PipelineLook(rawValue: film), preset.name)
        }
    }

    func testFilmReachesTheRecipeAndTheSnapshot() {
        let storage = CameraSettingsStorageImplementation()
        storage.film = .tungsten800

        XCTAssertEqual(PipelineSettings(storage: storage).recipe.look, .tungsten800)
        XCTAssertEqual(PresetMapperImplementation().snapshot(from: storage)[PresetConstants.filmKey],
                       .string("tungsten800"))

        storage.film = nil

        XCTAssertNil(PipelineSettings(storage: storage).recipe.look)
        XCTAssertNil(PresetMapperImplementation().snapshot(from: storage)[PresetConstants.filmKey])
    }

}
