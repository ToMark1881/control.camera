//
//  PhotoEditTests.swift
//  control.cameraTests
//

import CoreGraphics
import XCTest
@testable import control_camera

/// The state of the photo editor: its steps, and the controls it is shown with
final class PhotoEditTests: XCTestCase {

    private let wholePhoto = CGRect(x: 0, y: 0, width: 1, height: 1)
    private let presetsStorage = PresetsStorageStub()

    // MARK: - History

    func testTurnOfDialIsOneStep() {
        var history = PhotoEditHistory(opening: PhotoAdjustment(values: [:]))
        XCTAssertFalse(history.canUndo)
        XCTAssertFalse(history.isChanged)

        for level in 1...3 {
            history.current.values["contrast"] = .number(CGFloat(level))
        }
        history.commit()
        history.current.values["shadows"] = .number(2)
        history.commit()
        history.commit()

        history.undo()
        XCTAssertEqual(history.current.values, ["contrast": .number(3)])
        history.undo()
        XCTAssertEqual(history.current.values, [:])
        XCTAssertFalse(history.canUndo)
        XCTAssertFalse(history.isChanged)

        history.redo()
        XCTAssertEqual(history.current.values, ["contrast": .number(3)])
        XCTAssertTrue(history.isChanged)

        // A new step closes the way forward
        history.current.values["blackWhite"] = .bool(true)
        history.commit()
        XCTAssertFalse(history.canRedo)
    }

    func testChangeOfAllStepsAndSavedPresetAreNotSteps() {
        var history = PhotoEditHistory(opening: PhotoAdjustment(values: [:]))
        let id = UUID()

        history.setPreset(id)
        XCTAssertEqual(history.current.presetId, id)
        XCTAssertFalse(history.canUndo)
        XCTAssertFalse(history.isChanged)

        history.current.values["contrast"] = .number(1)
        history.commit()
        history.updateAll({ $0.cropRect = wholePhoto })
        history.undo()
        XCTAssertEqual(history.current.cropRect, wholePhoto)
        XCTAssertFalse(history.isChanged)
        history.redo()
        XCTAssertEqual(history.current.cropRect, wholePhoto)
    }

    // MARK: - Controls

    func testExposureOfRAWIsDevelopedOnTopOfTheShotOne() throws {
        let controls = makeControls(isRAW: true)
        var edit = controls.makeOpeningEdit(from: PhotoAdjustment(values: ["exposureValue": .number(3)]))
        XCTAssertEqual(level(of: .exposureValue, in: edit, controls), 3)

        controls.apply(try XCTUnwrap(RecipeCameraControl(type: .exposureValue, selected: -2)), to: &edit)

        XCTAssertEqual(edit.values["exposureValue"], .number(3))
        XCTAssertEqual(try XCTUnwrap(edit.development).exposure, -1, accuracy: 0.0001)
        XCTAssertEqual(level(of: .exposureValue, in: edit, controls), -2)

        controls.apply(try XCTUnwrap(RecipeCameraControl(type: .exposureValue, selected: 3)), to: &edit)
        XCTAssertNil(edit.development)
    }

    func testExposureOfOtherPhotosStaysInTheRecipe() throws {
        let controls = makeControls(isRAW: false)
        var edit = controls.makeOpeningEdit(from: nil)

        controls.apply(try XCTUnwrap(RecipeCameraControl(type: .exposureValue, selected: 4)), to: &edit)

        XCTAssertNil(edit.development)
        XCTAssertEqual(edit.values["exposureValue"], .number(4))
        XCTAssertTrue(controls.isChanged(.exposureValue, in: edit))
    }

    func testWhiteBalanceControlsResetEachOther() throws {
        for isRAW in [true, false] {
            let controls = makeControls(isRAW: isRAW)
            var edit = controls.makeOpeningEdit(from: nil)

            controls.apply(WhiteBalancePresetCameraControl(preset: .cloudy), to: &edit)
            XCTAssertTrue(controls.isChanged(.whiteBalancePreset, in: edit))
            XCTAssertNil(level(of: .whiteBalance, in: edit, controls))

            let selected: CGFloat = isRAW ? 6_000 : 7
            controls.apply(makeTemperature(selected), to: &edit)
            XCTAssertFalse(controls.isChanged(.whiteBalancePreset, in: edit))
            XCTAssertEqual(level(of: .whiteBalance, in: edit, controls), selected)

            controls.apply(makeTemperature(nil), to: &edit)
            XCTAssertNil(edit.development)
        }
    }

    func testEveryWarmthComesBackToItsRow() {
        let controls = makeControls(isRAW: false)

        for warmth in stride(from: CGFloat(-10), through: 10, by: 1) {
            var edit = controls.makeOpeningEdit(from: nil)
            controls.apply(makeTemperature(warmth), to: &edit)
            XCTAssertEqual(level(of: .whiteBalance, in: edit, controls), warmth == 0 ? nil : warmth)
        }
    }

    func testFormCutsTheMiddleOfThePhoto() throws {
        let controls = makeControls(isRAW: false, size: CGSize(width: 400, height: 300))
        var edit = controls.makeOpeningEdit(from: nil)
        XCTAssertEqual(edit.cropRect, wholePhoto)

        let control = FormCameraControl()
        control.valueType = .array(ArrayControlValue(array: ["1:1"], selected: "1:1"))
        controls.apply(control, to: &edit)

        XCTAssertEqual(edit.cropRect, CGRect(x: 0.125, y: 0, width: 0.75, height: 1))
        XCTAssertEqual(controls.makeSettings(for: edit).cropRect, edit.cropRect)
    }

    /// A photo shot with the app opens exactly as the camera has saved it
    func testShotLookIsKept() throws {
        let shot: [String: PresetValue] = ["contrast": .number(3), "form": .string("1:1"), "whiteBalance": .number(4_000),
                                           "film": .string("golden200")]
        let controls = makeControls(isRAW: false, size: CGSize(width: 300, height: 400))
        let edit = controls.makeOpeningEdit(from: PhotoAdjustment(values: shot))

        XCTAssertEqual(edit.values, shot)
        XCTAssertNil(edit.development)
        XCTAssertEqual(edit.cropRect, CGRect(x: 0, y: 0.125, width: 1, height: 0.75))
        XCTAssertFalse(controls.isChanged(.whiteBalance, in: edit))
        XCTAssertTrue(controls.isChanged(.selectPreset, in: edit))
        XCTAssertEqual(controls.makeSettings(for: edit).recipe.look, .golden200)
    }

    /// The editor brings the look of the camera back even after its own edit was saved
    func testShotLookSurvivesTheEdit() throws {
        let shot: [String: PresetValue] = ["contrast": .number(3)]
        let controls = makeControls(isRAW: false)
        var edit = controls.makeOpeningEdit(from: PhotoAdjustment(values: shot))
        edit.values["contrast"] = .number(-5)

        let saved = try JSONDecoder().decode(PhotoAdjustment.self, from: JSONEncoder().encode(edit))
        XCTAssertEqual(controls.makeOpeningEdit(from: saved).shotValues, shot)
        XCTAssertNil(controls.makeOpeningEdit(from: nil).shotValues)
    }

    // MARK: - Crop

    func testCropStaysInsideThePhotoAndKeepsItsForm() throws {
        let controls = makeControls(isRAW: false, size: CGSize(width: 400, height: 300))
        var edit = controls.makeOpeningEdit(from: nil)
        controls.apply(makeForm("1:1"), to: &edit)

        // The photo goes to the right by a tenth of the frame, the frame over it to the left
        controls.moveCrop(of: &edit, by: CGPoint(x: 0.1, y: 0.4), scale: 1)
        assertEqual(edit.cropRect, CGRect(x: 0.05, y: 0, width: 0.75, height: 1))

        controls.moveCrop(of: &edit, by: CGPoint(x: -9, y: 0), scale: 1)
        assertEqual(edit.cropRect, CGRect(x: 0.25, y: 0, width: 0.75, height: 1))

        controls.moveCrop(of: &edit, by: .zero, scale: 2)
        assertEqual(edit.cropRect, CGRect(x: 0.4375, y: 0.25, width: 0.375, height: 0.5))
        XCTAssertEqual(controls.cropAspectRatio(of: edit), 1, accuracy: 0.0001)

        controls.moveCrop(of: &edit, by: .zero, scale: 1_000)
        XCTAssertEqual(try XCTUnwrap(edit.cropRect).width, 0.15, accuracy: 0.0001)

        controls.moveCrop(of: &edit, by: .zero, scale: 0.0001)
        XCTAssertEqual(try XCTUnwrap(edit.cropRect).height, 1, accuracy: 0.0001)

        controls.resetCrop(of: &edit)
        XCTAssertEqual(edit, controls.makeOpeningEdit(from: nil))
    }

    func testNewFormKeepsTheZoomAndTheSameOneKeepsThePlace() throws {
        let controls = makeControls(isRAW: false)
        var edit = controls.makeOpeningEdit(from: nil)
        controls.moveCrop(of: &edit, by: CGPoint(x: 0.3, y: 0.3), scale: 2)
        let moved = edit

        controls.apply(makeForm("Original"), to: &edit)
        XCTAssertEqual(edit, moved)

        controls.apply(makeForm("1:1"), to: &edit)
        assertEqual(edit.cropRect, CGRect(x: 0.25, y: 0.3125, width: 0.5, height: 0.375))
        XCTAssertFalse(controls.hasSameForm(edit, moved))
    }

    // MARK: - Presets

    func testPresetTakesThePlaceOfThePreviousOneOnly() throws {
        let controls = makeControls(isRAW: false)
        var edit = controls.makeOpeningEdit(from: nil)
        edit.values["contrast"] = .number(4)
        let ownLook = edit

        let tungsten = try XCTUnwrap(controls.presets.first(where: { $0.name == "Tungsten 800" }))
        let vivid = try XCTUnwrap(controls.presets.first(where: { $0.name == "Vivid 100" }))

        controls.apply(tungsten, to: &edit)
        XCTAssertEqual(controls.selectedPreset(of: edit)?.id, tungsten.id)
        XCTAssertEqual(edit.values["halation"], .number(6))

        controls.apply(vivid, to: &edit)
        XCTAssertEqual(controls.selectedPreset(of: edit)?.id, vivid.id)
        XCTAssertNil(edit.values["halation"])
        XCTAssertEqual(edit.values["contrast"], .number(4))

        controls.apply(nil, to: &edit)
        XCTAssertEqual(edit, ownLook)
        XCTAssertNil(presetsStorage.selectedPresetId)
    }

    /// A preset saved in the editor gives the same look in the editor and holds only what the camera knows
    func testSavedPresetGivesTheSameLook() throws {
        for isRAW in [true, false] {
            let controls = makeControls(isRAW: isRAW, size: CGSize(width: 400, height: 300))
            let shot = PhotoAdjustment(values: ["whiteBalance": .number(4_000), "exposureValue": .number(2)])
            var edit = controls.makeOpeningEdit(from: isRAW ? shot : nil)
            controls.apply(try XCTUnwrap(RecipeCameraControl(type: .exposureValue, selected: 5)), to: &edit)
            controls.apply(WhiteBalancePresetCameraControl(preset: .cloudy), to: &edit)
            controls.apply(makeForm("16:9"), to: &edit)

            let values = controls.makePresetValues(from: edit)
            XCTAssertEqual(values, ["exposureValue": .number(5), "form": .string("9:16"),
                                    "whiteBalancePreset": .string(WhiteBalancePreset.cloudy.rawValue)])

            var otherEdit = controls.makeOpeningEdit(from: isRAW ? shot : nil)
            let preset = presetsStorage.createPreset(values: values)
            controls.apply(preset, to: &otherEdit)
            edit.presetId = preset.id
            XCTAssertEqual(otherEdit, edit)

            controls.apply(nil, to: &otherEdit)
            XCTAssertNil(otherEdit.development?.whiteBalance)
            XCTAssertEqual(level(of: .exposureValue, in: otherEdit, controls), 0)
            XCTAssertEqual(otherEdit.cropRect, wholePhoto)
        }
    }

    func testTemperatureOfPresetComesBack() {
        let controls = makeControls(isRAW: false)
        var edit = controls.makeOpeningEdit(from: nil)

        controls.apply(presetsStorage.createPreset(values: ["whiteBalance": .number(4_000)]), to: &edit)

        XCTAssertEqual(edit.development?.whiteBalance, Recipe.WhiteBalance(temperature: 4_000, tint: nil))
        XCTAssertEqual(controls.makePresetValues(from: edit), ["whiteBalance": .number(4_000)])
    }

    // MARK: - PRO

    /// Without the subscription the PRO values of a photo stay or go away, but never change
    func testProValuesCanOnlyBeReset() throws {
        let controls = makeControls(isRAW: false)
        let edit = controls.makeOpeningEdit(from: PhotoAdjustment(values: ["noise": .number(3), "film": .string("golden200")]))
        let cases: [(control: CameraControl, isLocked: Bool)] = [
            (NoiseCameraControl(selected: 2), true),
            (NoiseCameraControl(selected: 3), false),
            (NoiseCameraControl(selected: 0), false),
            (try XCTUnwrap(RecipeCameraControl(type: .gamma, selected: 1)), true),
            (try XCTUnwrap(RecipeCameraControl(type: .exposureValue, selected: 5)), false),
            (ColorCorrectionCameraControl(channel: .contrast, selected: 4), false)
        ]

        for (control, isLocked) in cases {
            var changed = edit
            controls.apply(control, to: &changed)
            XCTAssertEqual(controls.addsProValues(changed, to: edit), isLocked, "\(control.controlType)")
        }
    }

    func testLockedPresetGivesOnlyItsFreeValues() throws {
        let controls = makeControls(isRAW: false)
        let opening = controls.makeOpeningEdit(from: nil)
        let own = presetsStorage.createPreset(values: ["contrast": .number(4), "gamma": .number(2)])
        var edit = opening

        controls.applyFreeValues(of: try XCTUnwrap(controls.presets.first), to: &edit)
        XCTAssertEqual(edit, opening)

        controls.applyFreeValues(of: own, to: &edit)
        XCTAssertEqual(edit.values["contrast"], .number(4))
        XCTAssertNil(edit.values["gamma"])
        XCTAssertFalse(controls.addsProValues(edit, to: opening))
        XCTAssertEqual(controls.selectedPreset(of: edit)?.id, own.id)
    }

    func testOnlyTheControlsOfTheUserAreCounted() throws {
        let controls = makeControls(isRAW: false)
        let opening = controls.makeOpeningEdit(from: PhotoAdjustment(values: ["contrast": .number(3), "film": .string("golden200")]))
        var edit = opening

        controls.apply(try XCTUnwrap(controls.presets.first(where: { $0.name == "Tungsten 800" })), to: &edit)
        XCTAssertEqual(controls.controlsSetByUser(in: edit, since: opening), [])

        controls.apply(NoiseCameraControl(selected: 1), to: &edit)
        controls.apply(WhiteBalancePresetCameraControl(preset: .cloudy), to: &edit)
        controls.moveCrop(of: &edit, by: .zero, scale: 2)
        XCTAssertEqual(controls.controlsSetByUser(in: edit, since: opening), [.noise, .whiteBalancePreset, .form])
    }

    // MARK: - Board

    func testDefaultBoardIsValid() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "DefaultEditorArrangement", withExtension: "json"))
        let board = try JSONDecoder().decode([ControlArrangement].self, from: Data(contentsOf: url))
        let shooting: [ControlType] = [.device, .zoom, .focus, .exposure, .iso, .flash, .format, .library, .ui]

        XCTAssertFalse(board.contains(where: { $0.type == .empty || $0.type.isDockControl || shooting.contains($0.type) }))
        XCTAssertTrue(board.allSatisfy({ (0..<9).contains($0.index) && (0..<3).contains($0.page) }))
        XCTAssertEqual(Set(board.map(\.type)).count, board.count)
        XCTAssertEqual(Set(board.map({ $0.page * 9 + $0.index })).count, board.count)
    }

    // MARK: - Support

    private func makeForm(_ name: String) -> CameraControl {
        let control = FormCameraControl()
        control.valueType = .array(ArrayControlValue(array: [name], selected: name))

        return control
    }

    private func assertEqual(_ rect: CGRect?, _ expected: CGRect, line: UInt = #line) {
        guard let rect = rect else { return XCTFail("There is no crop", line: line) }

        XCTAssertEqual(rect.minX, expected.minX, accuracy: 0.0001, line: line)
        XCTAssertEqual(rect.minY, expected.minY, accuracy: 0.0001, line: line)
        XCTAssertEqual(rect.width, expected.width, accuracy: 0.0001, line: line)
        XCTAssertEqual(rect.height, expected.height, accuracy: 0.0001, line: line)
    }

    private func makeControls(isRAW: Bool, size: CGSize = CGSize(width: 300, height: 400)) -> PhotoEditControls {
        return PhotoEditControls(presetMapper: PresetMapperImplementation(),
                                 presetsStorage: presetsStorage,
                                 photo: PreviewedPhoto(size: size,
                                                       isRAW: isRAW,
                                                       asShotTemperature: isRAW ? 5_100 : nil))
    }

    private func makeTemperature(_ selected: CGFloat?) -> CameraControl {
        return PhotoTemperatureControl(defaultValue: "As Shot",
                                       range: RangeControlValue(min: -10, max: 10, step: 1, selected: selected),
                                       start: 0)
    }

    private func level(of type: ControlType, in edit: PhotoAdjustment, _ controls: PhotoEditControls) -> CGFloat? {
        guard case let .rangeWithDefault(value)? = controls.makeControl(for: type, from: edit)?.valueType else { return nil }

        return value.range.selected
    }

}

/// The presets of the app stay as they are
private final class PresetsStorageStub: PresetsStorage {

    private(set) var presets = [CameraPreset]()
    let builtInPresets = CameraPreset.films
    var selectedPresetId: UUID?
    var selectedPreset: CameraPreset?

    func createPreset(values: [String: PresetValue]) -> CameraPreset {
        let preset = CameraPreset(id: UUID(), name: "Preset \(presets.count + 1)", values: values, updatedAt: Date())
        presets.append(preset)

        return preset
    }

    func updatePreset(id: UUID, values: [String: PresetValue]) {}
    func renamePreset(id: UUID, name: String) {}
    func deletePreset(id: UUID) {}

    func preset(named name: String) -> CameraPreset? {
        return (builtInPresets + presets).first(where: { $0.name == name })
    }

}
