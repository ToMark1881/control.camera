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
    case exposureValue
    case gamma
    case shoulder
    case lift
    case highlights
    case shadows
    case chrome
    case look
    case bloomLevel
    case bloom
    case halation
    case grainSize
    case savePreset
    case selectPreset
    case managePresets
    case empty
    
    var title: String {
        switch self {
        case .flash:
            LS.Control.flash
        case .form:
            LS.Control.form
        case .device:
            LS.Control.device
        case .zoom:
            LS.Control.zoom
        case .ui:
            LS.Control.ui
        case .library:
            LS.Control.library
        case .focus:
            LS.Control.focus
        case .exposure:
            LS.Control.exposure
        case .iso:
            LS.Control.iso
        case .whiteBalance:
            LS.Control.whiteBalance
        case .whiteBalancePreset:
            LS.Control.whiteBalancePreset
        case .shutter:
            LS.Control.shutter
        case .arrange:
            LS.Control.arrange
        case .format:
            LS.Control.format
        case .frame:
            LS.Control.frame
        case .borderColor:
            LS.Control.borderColor
        case .noise:
            LS.Control.noise
        case .contrast:
            LS.Control.contrast
        case .red:
            LS.Control.red
        case .green:
            LS.Control.green
        case .blue:
            LS.Control.blue
        case .blackWhite:
            LS.Control.blackWhite
        case .exposureValue:
            LS.Control.exposureValue
        case .gamma:
            LS.Control.gamma
        case .shoulder:
            LS.Control.shoulder
        case .lift:
            LS.Control.lift
        case .highlights:
            LS.Control.highlights
        case .shadows:
            LS.Control.shadows
        case .chrome:
            LS.Control.chrome
        case .look:
            LS.Control.look
        case .bloomLevel:
            LS.Control.bloomLevel
        case .bloom:
            LS.Control.bloom
        case .halation:
            LS.Control.halation
        case .grainSize:
            LS.Control.grainSize
        case .savePreset:
            LS.Control.savePreset
        case .selectPreset:
            LS.Control.selectPreset
        case .managePresets:
            LS.Control.managePresets
        case .empty:
            ""
        }
    }
    
    /// The values of the controls are English in the presets, in the edits of
    /// photos and in the analytics. Only the text on the screen is translated
    func title(ofValue value: String) -> String {
        // The rest of the values are names of presets, "Daylight" can be one too
        if self == .selectPreset, value != PresetConstants.virtualOffPresetName {
            return value
        }

        return ControlType.valueTitles[value] ?? value
    }

    static let valueTitles: [String: String] = [
        "Auto": LS.Value.auto,
        PresetConstants.virtualOffPresetName: LS.Value.off,
        WhiteBalancePresetCameraControl.customTitle: LS.Value.custom,
        PhotoEditControls.originalForm: LS.Value.original,
        PhotoEditControls.asShotTitle: LS.Value.asShot,
        WhiteBalancePreset.tungsten.rawValue: LS.Value.tungsten,
        WhiteBalancePreset.fluorescent.rawValue: LS.Value.fluorescent,
        WhiteBalancePreset.daylight.rawValue: LS.Value.daylight,
        WhiteBalancePreset.cloudy.rawValue: LS.Value.cloudy,
        WhiteBalancePreset.shade.rawValue: LS.Value.shade,
        BorderColorCameraControl.BorderColor.white.rawValue: LS.Value.white,
        BorderColorCameraControl.BorderColor.black.rawValue: LS.Value.black,
        AvailableVideoDevice.DeviceType.wide.title: LS.Value.lensWide,
        AvailableVideoDevice.DeviceType.telephoto.title: LS.Value.lensTele,
        AvailableVideoDevice.DeviceType.ultraWide.title: LS.Value.lensUltraWide,
        AvailableVideoDevice.DeviceType.front.title: LS.Value.lensFront
    ]

    /// Controls pinned to the dock row below the grid, always in this
    /// order. They can not be removed, rearranged or hidden, and they
    /// never appear in the controls list or in stored arrangements
    static let dockControls: [ControlType] = [.arrange, .shutter, .selectPreset]

    var isDockControl: Bool {
        return ControlType.dockControls.contains(self)
    }

    /// Dials of the new pipeline recipe (RecipeCameraControl). They exist
    /// only while FeatureFlags.isNewPipelineEnabled is on
    static let recipeControlTypes: [ControlType] = [.exposureValue, .gamma, .shoulder, .lift, .highlights, .shadows, .chrome, .look, .bloomLevel, .bloom, .halation, .grainSize]

    var isRecipeControl: Bool {
        return ControlType.recipeControlTypes.contains(self)
    }

    /// Controls available only with the PRO subscription
    static let proControlTypes: [ControlType] = [.red, .green, .blue, .noise, .grainSize,
                                                 .gamma, .shoulder, .lift, .chrome, .look,
                                                 .bloom, .bloomLevel, .halation, .format]

    var isProControl: Bool {
        return ControlType.proControlTypes.contains(self)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        let rawString = try container.decode(String.self)
        self = ControlType(rawValue: rawString) ?? .empty
    }
}
