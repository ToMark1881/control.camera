//
//  PhotoAdjustment.swift
//  control.camera
//

import CoreGraphics
import Foundation
import Photos

/// The look of a photo as the values of its controls, the same ones a preset
/// holds. Photos keeps it next to the edited file, so the controls can be
/// restored later and the edit repeated from the original
struct PhotoAdjustment: Codable, Equatable {

    private enum Constants {
        /// The library finds the photos shot with the app by its prefix
        static let shotFormatIdentifier = "tomark.controlcamera.recipe"
        /// Another prefix on purpose: a photo that came from elsewhere must
        /// not be taken for one shot with the app
        static let importedFormatIdentifier = "tomark.controledit.recipe"
        /// Added when the edit was made over the look of another app
        static let overAnotherEditSuffix = ".over"
        static let formatVersion = "2"
        /// Held the recipe instead of the control values
        static let recipeFormatVersion = "1"
    }

    /// Only the values that differ from the base settings, as in CameraPreset
    var values: [String: PresetValue]
    /// Set by the editor only. The white balance in `values` is the one
    /// the camera had, it is already in the pixels
    var development: PhotoDevelopment?
    /// PipelineSettings.cropRect
    var cropRect: CGRect?
    /// The preset the values came from. They may have been changed since
    var presetId: UUID?
    /// `values` as the camera saved them. Kept by the editor to come back to
    var shotValues: [String: PresetValue]?

}

extension PhotoAdjustment {

    static func canRead(_ data: PHAdjustmentData) -> Bool {
        return [Constants.shotFormatIdentifier, Constants.importedFormatIdentifier].contains(data.formatIdentifier)
            && [Constants.formatVersion, Constants.recipeFormatVersion].contains(data.formatVersion)
    }

    /// Main thread only: a version 1 look goes through the control models
    init(data: PHAdjustmentData, presetMapper: PresetMapper) throws {
        guard PhotoAdjustment.canRead(data) else {
            throw CocoaError(.fileReadUnknown)
        }

        if data.formatVersion == Constants.recipeFormatVersion {
            values = try JSONDecoder().decode(RecipeAdjustment.self, from: data.data).values(presetMapper: presetMapper)
        } else {
            self = try JSONDecoder().decode(PhotoAdjustment.self, from: data.data)
        }
    }

    /// - Parameter isOverAnotherEdit: Photos keeps only the original, and this edit does not fit it.
    /// The app can not read such data, so it gets the photo as it looks
    func makeAdjustmentData(isShotWithControl: Bool, isOverAnotherEdit: Bool = false) throws -> PHAdjustmentData {
        let formatIdentifier = isShotWithControl ? Constants.shotFormatIdentifier : Constants.importedFormatIdentifier

        return PHAdjustmentData(formatIdentifier: formatIdentifier
                                    + (isOverAnotherEdit ? Constants.overAnotherEditSuffix : ""),
                                formatVersion: Constants.formatVersion,
                                data: try JSONEncoder().encode(self))
    }

}

/// Version 1, read only: photos taken before the control values were stored
private struct RecipeAdjustment: Decodable {
    let recipe: Recipe
    let aspect: String
    let frameWidth: CGFloat
    let frameColor: String
    let red: CGFloat
    let green: CGFloat
    let blue: CGFloat
    let blackAndWhite: Bool

    func values(presetMapper: PresetMapper) -> [String: PresetValue] {
        var values: [ControlType: PresetValue] = [
            .form: .string(aspect),
            .frame: .number(frameWidth),
            .borderColor: .string(frameColor),
            .noise: .number(level(recipe.grainAmount)),
            .contrast: .number(level(recipe.contrast)),
            .red: .number((red * 10).rounded()),
            .green: .number((green * 10).rounded()),
            .blue: .number((blue * 10).rounded()),
            .blackWhite: .bool(blackAndWhite)
        ]

        for type in ControlType.recipeControlTypes {
            values[type] = recipe.level(for: type).map({ .number(CGFloat($0)) })
        }

        // Only the named presets have a tint
        if let whiteBalance = recipe.whiteBalance {
            let preset = WhiteBalancePreset.allCases.first(where: {
                Float($0.temperature) == whiteBalance.temperature && $0.tint == whiteBalance.tint
            })

            if let preset = preset {
                values[.whiteBalancePreset] = .string(preset.rawValue)
            } else {
                values[.whiteBalance] = .number(CGFloat(whiteBalance.temperature))
            }
        }

        // The mapper knows the base values and leaves them out
        let storage = CameraSettingsStorageImplementation()
        values.compactMap({ presetMapper.makeControl(for: $0.key, from: $0.value) }).forEach(storage.store)
        storage.film = recipe.look == .neutral ? nil : recipe.look

        return presetMapper.snapshot(from: storage)
    }

    private func level(_ amount: Float) -> CGFloat {
        return CGFloat((amount * 10).rounded())
    }
}
