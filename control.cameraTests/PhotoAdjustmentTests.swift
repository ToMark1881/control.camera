//
//  PhotoAdjustmentTests.swift
//  control.cameraTests
//

import Photos
import XCTest
@testable import control_camera

final class PhotoAdjustmentTests: XCTestCase {

    private let mapper = PresetMapperImplementation()

    /// Every control away from its base value
    private let values: [String: PresetValue] = [
        "form": .string("9:16"), "frame": .number(4), "borderColor": .string("Black"),
        "noise": .number(3), "contrast": .number(-7), "red": .number(1), "green": .number(-2), "blue": .number(9),
        "blackWhite": .bool(true), "whiteBalancePreset": .string("Fluorescent"),
        "exposureValue": .number(-3), "gamma": .number(7), "shoulder": .number(6), "lift": .number(-9),
        "highlights": .number(3), "shadows": .number(-6), "chrome": .number(7), "look": .number(7),
        "bloomLevel": .number(9), "bloom": .number(3), "halation": .number(6), "grainSize": .number(4)
    ]

    func testValuesCoverEveryControl() {
        // WB Temp is the other half of the White Balance control
        let types = Set(mapper.presetableControlTypes.map({ $0.rawValue })).subtracting(["whiteBalance"])

        XCTAssertEqual(Set(values.keys), types)
    }

    // MARK: - Version 2

    func testValuesAreReadBack() throws {
        var adjustment = PhotoAdjustment(values: values)
        adjustment.development = PhotoDevelopment(exposure: -0.6, whiteBalance: .init(temperature: 3_200, tint: nil))
        adjustment.cropRect = CGRect(x: 0.1, y: 0.2, width: 0.5, height: 0.6)
        let data = try adjustment.makeAdjustmentData(isShotWithControl: true)

        XCTAssertEqual(try PhotoAdjustment(data: data, presetMapper: mapper), adjustment)
    }

    /// PhotoLibraryService looks for this prefix after the app is installed again
    func testOnlyPhotosShotWithControlHaveItsPrefix() throws {
        let adjustment = PhotoAdjustment(values: values)
        let shot = try adjustment.makeAdjustmentData(isShotWithControl: true)
        let imported = try adjustment.makeAdjustmentData(isShotWithControl: false)

        XCTAssertTrue(shot.formatIdentifier.hasPrefix("tomark.controlcamera."))
        XCTAssertFalse(imported.formatIdentifier.hasPrefix("tomark.controlcamera."))
        XCTAssertEqual(try PhotoAdjustment(data: imported, presetMapper: mapper), adjustment)
    }

    /// Photos must hand over the photo as it looks: the edit does not fit the original
    func testEditOverAnotherAppIsNotRead() throws {
        for isShotWithControl in [true, false] {
            let data = try PhotoAdjustment(values: values).makeAdjustmentData(isShotWithControl: isShotWithControl,
                                                                              isOverAnotherEdit: true)

            XCTAssertFalse(PhotoAdjustment.canRead(data))
            XCTAssertEqual(data.formatIdentifier.hasPrefix("tomark.controlcamera."), isShotWithControl)
        }
    }

    func testEditsOfOtherAppsAreNotRead() {
        let other = PHAdjustmentData(formatIdentifier: "com.apple.photo", formatVersion: "1", data: Data())
        let newer = PHAdjustmentData(formatIdentifier: "tomark.controlcamera.recipe", formatVersion: "3", data: Data())

        XCTAssertFalse(PhotoAdjustment.canRead(other))
        XCTAssertFalse(PhotoAdjustment.canRead(newer))
        XCTAssertThrowsError(try PhotoAdjustment(data: other, presetMapper: mapper))
    }

    // MARK: - Version 1

    func testRecipeOfVersion1GivesTheControlsBack() throws {
        XCTAssertEqual(try readVersion1(of: storage(with: values)), values)
    }

    func testEveryDialLevelSurvivesVersion1() throws {
        for type in ControlType.recipeControlTypes {
            let scale = try XCTUnwrap(RecipeCameraControl.scale(for: type))

            for level in stride(from: scale.min, through: scale.max, by: 1) {
                let expected = level == scale.neutral ? [:] : [type.rawValue: PresetValue.number(level)]

                XCTAssertEqual(try readVersion1(of: storage(with: expected)), expected, "\(type.rawValue) \(level)")
            }
        }
    }

    func testFilmAndTemperatureOfVersion1() throws {
        let film: [String: PresetValue] = ["film": .string("tungsten800"), "whiteBalance": .number(4_400)]
        let weakFilm = film.merging(["look": .number(4)], uniquingKeysWith: { $1 })

        XCTAssertEqual(try readVersion1(of: storage(with: film)), film)
        XCTAssertEqual(try readVersion1(of: storage(with: weakFilm)), weakFilm)
    }

    /// A file as the first version wrote it: a new field of the recipe must
    /// not make the old photos unreadable
    func testStoredVersion1IsStillReadable() throws {
        let json = """
        {"recipe":{"exposure":0.4,"gamma":1,"shoulder":0,"lift":1,"contrast":0.3,"highlights":0,"shadows":0,\
        "chrome":0,"lookStrength":1,"bloomThreshold":0.8,"bloomAmount":0,"halationAmount":0,"grainAmount":0,\
        "grainSize":1},"aspect":"1:1","frameWidth":0,"frameColor":"White","red":0,"green":0,"blue":0,\
        "blackAndWhite":false}
        """

        XCTAssertEqual(try readVersion1(Data(json.utf8)),
                       ["exposureValue": .number(2), "contrast": .number(3), "form": .string("1:1")])
    }

}

private extension PhotoAdjustmentTests {

    /// What the camera stored before the control values
    struct Version1: Encodable {
        let recipe: Recipe
        let aspect: String
        let frameWidth: CGFloat
        let frameColor: String
        let red: CGFloat
        let green: CGFloat
        let blue: CGFloat
        let blackAndWhite: Bool
    }

    func storage(with values: [String: PresetValue]) -> CameraSettingsStorage {
        let storage = CameraSettingsStorageImplementation()

        for type in mapper.presetableControlTypes {
            mapper.makeControl(for: type, from: values[type.rawValue]).map(storage.store)
        }

        if case .string(let film)? = values[PresetConstants.filmKey] {
            storage.film = PipelineLook(rawValue: film)
        }

        return storage
    }

    func readVersion1(of storage: CameraSettingsStorage) throws -> [String: PresetValue] {
        let settings = PipelineSettings(storage: storage)

        return try readVersion1(JSONEncoder().encode(Version1(recipe: settings.recipe,
                                                              aspect: storage.formControl.aspectRatio.rawValue,
                                                              frameWidth: settings.frameRelativeWidth,
                                                              frameColor: storage.borderColorControl.selectedColor.rawValue,
                                                              red: settings.channels.red,
                                                              green: settings.channels.green,
                                                              blue: settings.channels.blue,
                                                              blackAndWhite: settings.isBlackWhiteActive)))
    }

    func readVersion1(_ data: Data) throws -> [String: PresetValue] {
        let adjustmentData = PHAdjustmentData(formatIdentifier: "tomark.controlcamera.recipe",
                                              formatVersion: "1",
                                              data: data)

        return try PhotoAdjustment(data: adjustmentData, presetMapper: mapper).values
    }

}
