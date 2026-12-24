//
//  RangePickerAccessibleView.swift
//  control.camera
//

import UIKit

/// The whole control is one adjustable element for VoiceOver: a swipe up or
/// down turns it by one row
final class RangePickerAccessibleView: UIView {

    weak var titleLabel: UILabel?
    weak var valueLabel: UILabel?
    var onStep: ((_ offset: Int) -> Void)?

    override var isAccessibilityElement: Bool {
        get { return true }
        set {}
    }

    override var accessibilityLabel: String? {
        get { return titleLabel?.text }
        set {}
    }

    override var accessibilityValue: String? {
        get { return valueLabel?.text }
        set {}
    }

    override var accessibilityTraits: UIAccessibilityTraits {
        get { return isUserInteractionEnabled ? .adjustable : [.adjustable, .notEnabled] }
        set {}
    }

    override func accessibilityIncrement() {
        onStep?(1)
    }

    override func accessibilityDecrement() {
        onStep?(-1)
    }

}
