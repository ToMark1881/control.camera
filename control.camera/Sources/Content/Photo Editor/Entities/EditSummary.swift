//  VIPER Template created by Vladyslav Vdovychenko
//
//  EditSummary.swift
//  control.camera
//

import Foundation

/// One saved edit, for the analytics. Holds no name the user gave to a preset
struct EditSummary {
    let isRAW: Bool
    let isLivePhoto: Bool
    let isShotWithControl: Bool
    let destination: PhotoSaveDestination
    let preset: CameraPreset?
    /// Turned in the editor, not set by the preset
    let controls: Set<ControlType>

    /// Every used control is a parameter of its own, as in ShootSummary
    var parameters: [String: String] {
        var parameters = ["source": isRAW ? "raw" : isLivePhoto ? "live" : "photo",
                          "isShotWithControl": "\(isShotWithControl)",
                          "destination": destinationName,
                          "preset": presetName]

        for control in controls {
            parameters["control.\(control.rawValue)"] = "true"
        }

        return parameters
    }

    private var destinationName: String {
        switch destination {
        case .copy:
            return "copy"
        case .convertedCopy(let type):
            return "copy.\(type.preferredFilenameExtension ?? "other")"
        case .replacement:
            return "replacement"
        }
    }

    private var presetName: String {
        guard let preset = preset else { return "off" }
        guard case .string(let film)? = preset.values[PresetConstants.filmKey] else { return "own" }

        return film
    }

}
