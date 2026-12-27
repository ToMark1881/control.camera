//
//  ControlGroup.swift
//  control.camera
//

import Foundation

/// Semantic groups of the camera controls. The order of the cases
/// defines the order of the sections in the controls list
enum ControlGroup: CaseIterable {
    case camera
    case composition
    case effects
    case presets
    case interface

    var title: String {
        switch self {
        case .camera:
            return LS.ControlGroup.camera
        case .composition:
            return LS.ControlGroup.composition
        case .effects:
            return LS.ControlGroup.effects
        case .presets:
            return LS.ControlGroup.presets
        case .interface:
            return LS.ControlGroup.interface
        }
    }
}

extension ControlType {

    var group: ControlGroup {
        switch self {
        case .flash, .device, .zoom, .focus, .exposure, .iso, .whiteBalance, .whiteBalancePreset:
            return .camera
        case .form, .format, .frame, .borderColor:
            return .composition
        case .contrast, .red, .green, .blue, .blackWhite, .noise,
             .exposureValue, .gamma, .shoulder, .lift, .highlights, .shadows, .chrome,
             .look, .bloomLevel, .bloom, .halation, .grainSize:
            return .effects
        case .savePreset, .selectPreset, .managePresets:
            return .presets
        case .ui, .library, .arrange, .shutter, .empty:
            return .interface
        }
    }

}
