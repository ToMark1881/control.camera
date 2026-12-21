//
//  ControlType.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 17.03.2024.
//

import Foundation

enum ControlType: String, CaseIterable, Codable {
    case flash
    case form
    case device
    case zoom
    case ui
    case library
    case focus
    case exposure
    case iso
    case whiteBalance
    case whiteBalancePreset
    case shutter
    case arrange
    case format
    case frame
    case borderColor
    case noise
    case contrast
    case red
    case green
    case blue
    case blackWhite
    case savePreset
    case selectPreset
    case managePresets
    case empty
    
    var title: String {
        switch self {
        case .flash:
            "Light"
        case .form:
            "Form"
        case .device:
            "Lens"
        case .zoom:
            "Zoom"
        case .ui:
            "UI"
        case .library:
            "Library"
        case .focus:
            "Focus"
        case .exposure:
            "Shutter Speed"
        case .iso:
            "ISO"
        case .whiteBalance:
            "WB Temp"
        case .whiteBalancePreset:
            "White Balance"
        case .shutter:
            "Shutter"
        case .arrange:
            "Arrange"
        case .format:
            "File Format"
        case .frame:
            "Border"
        case .borderColor:
            "Border Color"
        case .noise:
            "Noise"
        case .contrast:
            "Contrast"
        case .red:
            "Red"
        case .green:
            "Green"
        case .blue:
            "Blue"
        case .blackWhite:
            "B&W"
        case .savePreset:
            "Save Preset"
        case .selectPreset:
            "Preset"
        case .managePresets:
            "Manage Presets"
        case .empty:
            ""
        }
    }
    
    /// Controls pinned to the dock row below the grid, always in this
    /// order. They can not be removed, rearranged or hidden, and they
    /// never appear in the controls list or in stored arrangements
    static let dockControls: [ControlType] = [.arrange, .shutter, .selectPreset]

    var isDockControl: Bool {
        return ControlType.dockControls.contains(self)
    }

    /// Controls available only with the PRO subscription
    static let proControlTypes: [ControlType] = [.red, .green, .blue, .noise]

    var isProControl: Bool {
        return ControlType.proControlTypes.contains(self)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        let rawString = try container.decode(String.self)
        self = ControlType(rawValue: rawString) ?? .empty
    }
}
