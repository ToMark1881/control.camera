//
//  WhiteBalancePresetCameraControl.swift
//  control.camera
//

import Foundation

enum WhiteBalancePreset: String, CaseIterable {
    case tungsten = "Tungsten"
    case fluorescent = "Fluorescent"
    case daylight = "Daylight"
    case cloudy = "Cloudy"
    case shade = "Shade"

    /// Kelvin. Every value lies on the WB Temp control grid (step 200)
    var temperature: Int {
        switch self {
        case .tungsten:
            return 3_200
        case .fluorescent:
            return 4_000
        case .daylight:
            return 5_200
        case .cloudy:
            return 6_000
        case .shade:
            return 7_000
        }
    }

    /// Green (-150) … magenta (+150). Compensates the green cast of
    /// fluorescent lamps; the value has to be calibrated on a device
    var tint: Float {
        switch self {
        case .fluorescent:
            return 15
        default:
            return 0
        }
    }
}

class WhiteBalancePresetCameraControl: CameraControl {

    var controlType: ControlType {
        return .whiteBalancePreset
    }

    var valueType: CameraControlValueType!

    var elementHeight: CGFloat? {
        return 24.0
    }

    var defaultIndex: Range<Int>.Index? {
        return WhiteBalancePreset.allCases.firstIndex(of: .daylight)
    }

    /// nil stands for auto white balance
    var preset: WhiteBalancePreset? {
        guard case let .arrayWithDefault(value) = valueType,
              let selected = value.array.selected else {
            return nil
        }

        return WhiteBalancePreset(rawValue: selected)
    }

    /// The white balance is locked by the WB Temp control,
    /// so no preset describes it
    var isCustom: Bool {
        guard case let .arrayWithDefault(value) = valueType else {
            return false
        }

        return value.isDefaultSelected && value.defaultValue == Self.customTitle
    }

    private static let customTitle = "Custom"

    init(preset: WhiteBalancePreset? = nil, isCustom: Bool = false) {
        let arrayControlValue = ArrayControlValue(array: WhiteBalancePreset.allCases.map({ $0.rawValue }),
                                                  selected: preset?.rawValue)

        self.valueType = .arrayWithDefault(ArrayWithDefaultControlValue(defaultValue: isCustom ? Self.customTitle : "Auto",
                                                                        array: arrayControlValue))
    }

}
