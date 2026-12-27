//
//  LocalizationTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

/// Have to pass in every language: `xcodebuild test -testLanguage uk`
final class LocalizationTests: XCTestCase {

    private let mapper = PresetMapperImplementation()

    // MARK: - Stored values

    /// They are already in the presets and in the photos of the users
    func testStoredValuesDoNotChange() {
        XCTAssertEqual(WhiteBalancePreset.allCases.map({ $0.rawValue }),
                       ["Tungsten", "Fluorescent", "Daylight", "Cloudy", "Shade"])
        XCTAssertEqual(values(of: BorderColorCameraControl()), ["White", "Black"])
        XCTAssertEqual(PhotoEditControls.originalForm, "Original")
        XCTAssertEqual(PresetConstants.virtualOffPresetName, "Off")
    }

    func testOldPresetIsReadAndSavedAsItWas() throws {
        let json = """
        [{"id":"5B7C1B1E-3F0A-4E5B-9C39-0C5C1D7C7A11","name":"Daylight","updatedAt":0,"values":{\
        "whiteBalancePreset":{"string":{"_0":"Tungsten"}},"borderColor":{"string":{"_0":"Black"}},\
        "form":{"string":{"_0":"1:1"}},"blackWhite":{"bool":{"_0":true}}}}]
        """
        let preset = try XCTUnwrap(JSONDecoder().decode([CameraPreset].self, from: Data(json.utf8)).first)
        let storage = CameraSettingsStorageImplementation()
        mapper.presetableControlTypes
            .compactMap({ mapper.makeControl(for: $0, from: preset.values[$0.rawValue]) })
            .forEach(storage.store)

        XCTAssertEqual(storage.whiteBalancePresetControl?.preset, .tungsten)
        XCTAssertEqual(storage.borderColorControl?.selectedColor, .black)
        XCTAssertEqual(mapper.snapshot(from: storage), preset.values)
    }

    func testLensIsFoundByItsStoredValue() {
        let control = VideoDeviceCameraControl(for: [AvailableVideoDevice(type: .wide, captureDevice: .builtInWideAngleCamera),
                                                     AvailableVideoDevice(type: .front, captureDevice: .builtInWideAngleCamera)])
        control.valueType = .array(ArrayControlValue(array: control.controlValue.array, selected: "Front"))

        XCTAssertEqual(control.selectedDevice?.type, .front)
    }

    // MARK: - Titles

    func testEveryWordOnTheDrumsHasATitle() {
        let words = values(of: WhiteBalancePresetCameraControl()) + values(of: WhiteBalancePresetCameraControl(isCustom: true))
            + values(of: BorderColorCameraControl()) + values(of: FrameCameraControl(selected: 0))
            + ["Wide", "Tele", "Ultra Wide", "Front", "Original", "As Shot", "Auto", "Off"]

        XCTAssertEqual(words.filter({ ControlType.valueTitles[$0] == nil }), [])
    }

    func testNamesOfPresetsAreNotTranslated() {
        XCTAssertEqual(ControlType.selectPreset.title(ofValue: "Daylight"), "Daylight")
        XCTAssertEqual(ControlType.selectPreset.title(ofValue: "Off"), LS.Value.off)
        XCTAssertEqual(ControlType.whiteBalancePreset.title(ofValue: "Daylight"), LS.Value.daylight)
    }

    // MARK: - Texts

    func testMissingTextIsNotShownAsItsKey() {
        XCTAssertNotEqual(LS.Paywall.title, "Paywall.title")
        XCTAssertNotEqual(ControlType.halation.title, "Control.halation")
    }

    func testPluralForms() throws {
        try XCTSkipUnless(Bundle.main.preferredLocalizations.first == "en")

        XCTAssertEqual(LS.Library.photosCount(count: 1), "1 photo")
        XCTAssertEqual(LS.Library.photosCount(count: 12_345), "12345 photos")
        XCTAssertEqual(LS.Presets.settingsCount(count: 1), "1 setting")
        XCTAssertEqual(LS.Presets.savedLooks(count: 2), "2 saved looks")
        XCTAssertEqual(LS.Paywall.saving(percent: 40), "SAVE 40%")
    }

    private func values(of control: CameraControl) -> [String] {
        switch control.valueType {
        case .array(let value):
            return value.array
        case .arrayWithDefault(let value):
            return [value.defaultValue] + value.array.array
        case .rangeWithDefault(let value):
            return [value.defaultValue]
        default:
            return []
        }
    }

    func testTileTitleBreaksOnlyWhereItIsAllowed() {
        XCTAssertEqual("Weißabgleich".tileTitle.numberOfLines, 1)
        XCTAssertEqual("White Balance".tileTitle.numberOfLines, 2)
        XCTAssertEqual("シャッター\u{200B}スピード".tileTitle.text, "シャッター\nスピード")
        XCTAssertEqual("シャッター\u{200B}スピード".tileTitle.numberOfLines, 2)
        XCTAssertEqual("Farb\u{AD}temperatur".tileTitle.text, "Farb-\ntemperatur")
        XCTAssertEqual("Farb\u{AD}temperatur".tileTitle.numberOfLines, 2)
    }

}
