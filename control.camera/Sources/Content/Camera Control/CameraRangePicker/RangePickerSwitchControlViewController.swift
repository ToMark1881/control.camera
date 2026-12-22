//
//  RangePickerSwitchControlViewController.swift
//  control.camera
//

import EZLayout
import UIKit

/// A control with a range picker over it. A subclass is the picker's delegate
/// and data source, and sets itself in `setupUI`: the picker reads them when it loads
class RangePickerSwitchControlViewController: BaseSwitchControlViewController {

    private enum Constants {
        static let pickerVerticalInset: CGFloat = 8.0
    }

    // MARK: - UI Elements

    let rangePickerViewContainer = UIView()
    let rangePickerView = RangePickerViewController()

    // MARK: - Setup

    override func setupUI() {
        super.setupUI()

        rangePickerView.drumView = drumView
        drumView.fadingViews.append(rangePickerView.valueLabel)
    }

    override func setupSubviews() {
        super.setupSubviews()

        view.insertSubview(rangePickerViewContainer, belowSubview: arrangeButton)

        addChild(rangePickerView)
        rangePickerViewContainer.addSubview(rangePickerView.view)
        rangePickerView.didMove(toParent: self)
    }

    override func setupLayout() {
        super.setupLayout()

        rangePickerViewContainer.ezl.verticalToSuperview(insets: .vertical(Constants.pickerVerticalInset))
        rangePickerViewContainer.ezl.leading(to: frameImageView)
        rangePickerViewContainer.ezl.trailing(to: frameImageView)

        rangePickerView.view.ezl.edgesToSuperview()
    }

}
