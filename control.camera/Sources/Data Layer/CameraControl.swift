//
//  CameraControl.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 12.02.2024.
//

import Foundation

protocol CameraControl {
    var title: String { get }
    var controlType: ControlType { get }
    var valueType: CameraControlValueType! { get set }
    /// If isLightControl = true than control will be applied on willSelect(index). Property used for controls with RangePickerView
    var isLightControl: Bool { get }
    /// Row height for RangeSpinner
    var elementHeight: CGFloat? { get }
    /// RangePicker default (pre-selected) index. Used for Array/Range switch controls with default value
    var defaultIndex: Range<Int>.Index? { get }
    var shouldBeBlockedDuringArrangement: Bool { get }
    var couldBeArranged: Bool { get }
    /// Inverts the picker pan direction. Useful for controls at the bottom
    /// of the screen, where there is no room to swipe downwards
    var isPanDirectionInverted: Bool { get }
}

extension CameraControl {
    
    var title: String {
        return controlType.title
    }
    
    var isLightControl: Bool {
        return true
    }
    
    var elementHeight: CGFloat? {
        return nil
    }
    
    var defaultIndex: Range<Int>.Index? {
        return nil
    }
    
    var shouldBeBlockedDuringArrangement: Bool {
        return true
    }
    
    var couldBeArranged: Bool {
        return true
    }

    var isPanDirectionInverted: Bool {
        return false
    }

}

// MARK: - Value for the settings strip
extension CameraControl {

    /// The text of the current value and whether it is the auto or base one;
    /// nil for controls without a value
    var valueDescription: (value: String, isDefault: Bool)? {
        switch valueType {
        case .simple(let value):
            return (value.isActive ? LS.Value.on : LS.Value.off, !value.isActive)
        case .array(let value):
            return (controlType.title(ofValue: value.selected ?? value.array.first ?? ""), false)
        case .arrayWithDefault(let value):
            return (controlType.title(ofValue: value.array.selected ?? value.defaultValue), value.isDefaultSelected)
        case .range(let value):
            return (rangeDescription(of: value.selected ?? value.min, isWhole: value.step > 1), false)
        case .rangeWithDefault(let value):
            guard let selected = value.range.selected else {
                return (controlType.title(ofValue: value.defaultValue), true)
            }

            return (rangeDescription(of: selected, isWhole: value.range.step >= 1), false)
        case .action, .none:
            return nil
        }
    }

    /// The same rounding as in the range control modules
    private func rangeDescription(of value: CGFloat, isWhole: Bool) -> String {
        return isWhole ? Int(value).description : Double(value).controlDescription
    }

}
