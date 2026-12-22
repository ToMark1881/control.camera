//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ArrayWithDefaultSwitchControlViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import EZLayout
import UIKit

class ArrayWithDefaultSwitchControlViewController: RangePickerSwitchControlViewController {
    
    private enum Constants {
        static let defaultValueLabelHeight: CGFloat = 20.0
    }
    
    //MARK: - Injected
    
    var output: ArrayWithDefaultSwitchControlViewOutputProtocol!

    // MARK: - UI Elements
    
    private let switchDefaultValueLabel = UILabel()
    
    // MARK: - Private variables
    
    private var rangeData: [String] = [String]()
    private var elementHeight: CGFloat?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        output.onViewDidLoad()
        setupDoubleTapGesture()
    }
    
    override func setupUI() {
        super.setupUI()
        
        rangePickerView.delegate = self
        rangePickerView.dataSource = self
        
        setupLabel(switchDefaultValueLabel)
        
        arrangeButton.addAction(UIAction { [weak self] _ in self?.output.onArrangeButtonTap() }, for: .touchUpInside)
    }
    
    override func setupSubviews() {
        super.setupSubviews()
        
        view.insertSubview(switchDefaultValueLabel, belowSubview: arrangeButton)
    }
    
    override func setupLayout() {
        super.setupLayout()
        
        switchDefaultValueLabel.ezl.top(to: view, view.centerYAnchor, offset: Self.centerSpacing)
        pinToFrameSides(switchDefaultValueLabel)
        switchDefaultValueLabel.ezl.height(Constants.defaultValueLabelHeight)
    }
    
    func setupDoubleTapGesture() {
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(onDoubleTap))
        doubleTap.numberOfTapsRequired = 2
        
        view.addGestureRecognizer(doubleTap)
    }
    
    @objc
    func onDoubleTap() {
        output.onDoubleTap()
    }

}

extension ArrayWithDefaultSwitchControlViewController: ArrayWithDefaultSwitchControlViewInputProtocol {
    
    func update(with props: ArrayWithDefaultSwitchViewProps) {
        switchNameLabel.text = props.title
        rangeData = props.array
        elementHeight = props.elementHeight
        
        rangePickerView.isPanDirectionInverted = props.isPanDirectionInverted
        rangePickerView.reloadData()
        rangePickerView.setValueHidden(props.isDefaultValuePresented)
        switchDefaultValueLabel.isHidden = !props.isDefaultValuePresented
        switchDefaultValueLabel.text = props.defaultValue
        
        if let index = props.selectedIndex {
            rangePickerView.selectRow(at: index)
        }
    }
    
    func setEnabled(_ isEnabled: Bool) {
        switchNameLabel.textColor = isEnabled ? .white : .gray
        switchDefaultValueLabel.textColor = isEnabled ? .white : .gray
        rangePickerView.setEnabled(isEnabled)
        view.isUserInteractionEnabled = isEnabled
    }
    
    func preselect(index: Range<Int>.Index) {
        rangePickerView.preselectRow(at: index)
    }
    
    func setArrangeable(disabled: Bool) {
        if disabled {
            view.gestureRecognizers?.forEach({ view.removeGestureRecognizer($0) })
        } else {
            setupDoubleTapGesture()
        }
        
        rangePickerViewContainer.isUserInteractionEnabled = !disabled
    }
    
    func updateTitle(_ title: String) {
        switchNameLabel.text = title
    }

    func updateDefaultValue(_ value: String) {
        switchDefaultValueLabel.text = value
    }
    
}

extension ArrayWithDefaultSwitchControlViewController: RangePickerDataSource {
    
    func rangePickerView(numbersOfRowsForRangePicker rangePicker: RangePickerViewController) -> Int {
        return rangeData.count
    }
    
    func rangePickerView(_ rangePicker: RangePickerViewController, titleForRow row: Int) -> String? {
        return rangeData[safe: row]
    }
    
    func rangePickerView(_ rangePicker: RangePickerViewController, heightForRow row: Int) -> CGFloat {
        return elementHeight ?? 10.0
    }
    
}

extension ArrayWithDefaultSwitchControlViewController: RangePickerDelegate {
    
    func rangePickerView(_ rangePicker: RangePickerViewController, didSelectRow row: Int) {
        output.didSelect(index: row)
    }
    
    func rangePickerView(_ rangePicker: RangePickerViewController, willSelectRow row: Int) {
        rangePicker.setValueHidden(false)
        switchDefaultValueLabel.isHidden = true
        output.willSelect(index: row)
    }
    
}
