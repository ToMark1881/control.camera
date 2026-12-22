//
//  RecipeCameraControl.swift
//  control.camera
//

import Foundation

/// A dial of one Recipe parameter (new pipeline only). Like the color
/// correction controls it picks an integer level; Recipe.setLevel(_:for:)
/// turns the level into the real value
class RecipeCameraControl: CameraControl {

    struct Scale {
        let min: CGFloat
        let max: CGFloat
        /// The level that leaves the photo untouched
        let neutral: CGFloat
    }

    /// nil for a control type that is not a recipe dial
    static func scale(for type: ControlType) -> Scale? {
        switch type {
        case .exposureValue, .gamma, .lift, .highlights, .shadows:
            return Scale(min: -10, max: 10, neutral: 0)
        case .shoulder, .chrome, .look, .bloom, .halation:
            return Scale(min: 0, max: 10, neutral: 0)
        case .bloomLevel:
            return Scale(min: 0, max: 10, neutral: 2)
        case .grainSize:
            return Scale(min: 1, max: 4, neutral: 1)
        default:
            return nil
        }
    }

    let controlType: ControlType

    var valueType: CameraControlValueType!

    var elementHeight: CGFloat? {
        return 24.0
    }

    var selectedLevel: CGFloat {
        return controlValue.range.selected ?? neutralLevel
    }

    /// The level leaves the photo untouched
    var isNeutral: Bool {
        return selectedLevel == neutralLevel
    }

    private let neutralLevel: CGFloat

    init?(type: ControlType, selected: CGFloat? = nil) {
        guard let scale = RecipeCameraControl.scale(for: type) else {
            return nil
        }

        controlType = type
        neutralLevel = scale.neutral

        let range = RangeControlValue(min: scale.min, max: scale.max, step: 1, selected: selected ?? scale.neutral)
        valueType = .rangeWithDefault(RangeWithDefaultControlValue(defaultValue: Int(scale.neutral).description,
                                                                   range: range))
    }

}

extension RecipeCameraControl {

    var controlValue: RangeWithDefaultControlValue {
        guard case let .rangeWithDefault(value) = valueType else {
            fatalError("Wrong CameraControlValueType")
        }

        return value
    }

}
