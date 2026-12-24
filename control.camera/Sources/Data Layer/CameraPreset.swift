//
//  CameraPreset.swift
//  control.camera
//

import Foundation

enum PresetConstants {

    /// The name of the virtual "zero" preset. It is not stored in
    /// PresetsStorage: the select preset control always shows it as the
    /// first drum item, and choosing it resets every effect to the base
    /// values. User presets must never take this name, otherwise
    /// the select control could not tell them apart
    static let virtualOffPresetName = "Off"

    /// Longer names do not fit the preset drum and the manage screen
    static let maxNameLength = 12

    /// The key of the film look (PipelineLook.rawValue) in the preset
    /// values. Not a ControlType: a film has no control of its own.
    /// A preset with a film is PRO as a whole
    static let filmKey = "film"

    /// - Parameter key: of a value in a preset or in the edit of a photo
    static func isProKey(_ key: String) -> Bool {
        return key == filmKey || ControlType(rawValue: key)?.isProControl == true
    }

}

/// A saved look. Only the values that differ from the base
/// settings are stored, keyed by ControlType.rawValue
struct CameraPreset: Codable {
    let id: UUID
    var name: String
    var values: [String: PresetValue]
    var updatedAt: Date
}

enum PresetValue: Codable, Equatable {
    case number(CGFloat)
    case string(String)
    case bool(Bool)
}

// MARK: - Built-in film presets
extension CameraPreset {

    /// Film looks that come with the app: a cube plus the grain and the glow
    /// of the stock. The names are the app's own. The levels are taste
    /// values, to be tuned on a device. Not stored in PresetsStorage, so
    /// they can not be renamed or deleted
    static let films: [CameraPreset] = [
        film(1, .portrait400, name: "Portrait 400", noise: 2, halation: 1),
        film(2, .golden200, name: "Golden 200", noise: 2, halation: 1),
        film(3, .max400, name: "Max 400", noise: 3, halation: 1),
        film(4, .vivid100, name: "Vivid 100", noise: 1),
        film(5, .tungsten800, name: "Tungsten 800", noise: 4, halation: 6, bloom: 2),
        film(6, .verde400, name: "Verde 400", noise: 3, halation: 1)
    ]

    /// `number` makes the stable id that the selection is stored by
    private static func film(_ number: UInt8,
                             _ look: PipelineLook,
                             name: String,
                             noise: CGFloat,
                             halation: CGFloat = 0,
                             bloom: CGFloat = 0) -> CameraPreset {
        var values: [String: PresetValue] = [PresetConstants.filmKey: .string(look.rawValue),
                                             ControlType.noise.rawValue: .number(noise)]

        if halation > 0 {
            values[ControlType.halation.rawValue] = .number(halation)
        }

        if bloom > 0 {
            values[ControlType.bloom.rawValue] = .number(bloom)
        }

        return CameraPreset(id: UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, number)),
                            name: name,
                            values: values,
                            updatedAt: Date(timeIntervalSince1970: 0))
    }

}
