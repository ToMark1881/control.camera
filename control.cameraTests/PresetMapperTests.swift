//
//  PresetMapperTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

final class PresetMapperTests: XCTestCase {

    private let mapper = PresetMapperImplementation()

    private let presetKey = ControlType.whiteBalancePreset.rawValue
    private let temperatureKey = ControlType.whiteBalance.rawValue

    // MARK: - White balance

    func testAutoWhiteBalanceIsNotSaved() {
        let values = mapper.snapshot(from: storage(temperature: .auto, preset: WhiteBalancePresetCameraControl()))

        XCTAssertNil(values[presetKey])
        XCTAssertNil(values[temperatureKey])
    }

    func testNamedWhiteBalancePresetIsSavedAlone() {
        // The temperature control mirrors the preset, as on the camera screen
        let values = mapper.snapshot(from: storage(temperature: .locked(kelvinTemp: 3_200),
                                                   preset: WhiteBalancePresetCameraControl(preset: .tungsten)))

        XCTAssertEqual(values[presetKey], .string("Tungsten"))
        XCTAssertNil(values[temperatureKey])
    }

    func testCustomTemperatureIsSavedAlone() {
        let values = mapper.snapshot(from: storage(temperature: .locked(kelvinTemp: 4_400),
                                                   preset: WhiteBalancePresetCameraControl(isCustom: true)))

        XCTAssertEqual(values[temperatureKey], .number(4_400))
        XCTAssertNil(values[presetKey])
    }

    func testWhiteBalanceControlsAreRestored() throws {
        let preset = try XCTUnwrap(mapper.makeControl(for: .whiteBalancePreset,
                                                      from: .string("Tungsten")) as? WhiteBalancePresetCameraControl)
        XCTAssertEqual(preset.preset, .tungsten)

        let autoPreset = try XCTUnwrap(mapper.makeControl(for: .whiteBalancePreset,
                                                          from: nil) as? WhiteBalancePresetCameraControl)
        XCTAssertNil(autoPreset.preset)
        XCTAssertFalse(autoPreset.isCustom)

        let temperature = try XCTUnwrap(mapper.makeControl(for: .whiteBalance,
                                                           from: .number(4_400)) as? WhiteBalanceCameraControl)
        guard case .locked(let kelvinTemp) = temperature.whiteBalanceType else {
            return XCTFail("The temperature must be locked")
        }
        XCTAssertEqual(kelvinTemp, 4_400)

        let autoTemperature = try XCTUnwrap(mapper.makeControl(for: .whiteBalance,
                                                               from: nil) as? WhiteBalanceCameraControl)
        guard case .auto = autoTemperature.whiteBalanceType else {
            return XCTFail("No value means auto white balance")
        }
    }

    // MARK: - Recipe dials

    /// A PRO dial is reverted to the base control: if that one were not
    /// neutral, the revert would open the paywall again
    func testBaseRecipeControlsAreNeutral() throws {
        for type in ControlType.recipeControlTypes {
            let base = try XCTUnwrap(mapper.makeControl(for: type, from: nil) as? RecipeCameraControl)
            XCTAssertTrue(base.isNeutral, type.rawValue)

            let changed = try XCTUnwrap(mapper.makeControl(for: type, from: .number(3)) as? RecipeCameraControl)
            XCTAssertFalse(changed.isNeutral, type.rawValue)
        }
    }

}

private extension PresetMapperTests {

    func storage(temperature: WhiteBalanceType, preset: WhiteBalancePresetCameraControl) -> CameraSettingsStorage {
        let storage = CameraSettingsStorageImplementation()
        storage.store(WhiteBalanceCameraControl(type: temperature))
        storage.store(preset)

        return storage
    }

}
