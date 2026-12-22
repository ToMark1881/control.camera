//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ArraySwitchControlViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

class ArraySwitchControlViewController: RangePickerSwitchControlViewController {
    
    //MARK: - Injected
    
    var output: ArraySwitchControlViewOutputProtocol!

    // MARK: - Private variables
    
    private var rangeData: [String] = [String]()
    private var elementHeight: CGFloat?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        output.onViewDidLoad()
    }
    
    override func setupUI() {
        super.setupUI()
        
        rangePickerView.delegate = self
        rangePickerView.dataSource = self
        
        arrangeButton.addAction(UIAction { [weak self] _ in self?.output.onArrangeButtonTap() }, for: .touchUpInside)
    }
}

extension ArraySwitchControlViewController: ArraySwitchControlViewInputProtocol {
    
    func update(with props: ArraySwitchViewProps) {
        switchNameLabel.text = props.title
        rangeData = props.array
        elementHeight = props.elementHeight

        rangePickerView.isPanDirectionInverted = props.isPanDirectionInverted
        rangePickerView.reloadData()
        rangePickerView.selectRow(at: props.selectedIndex)
    }
    
    func setEnabled(_ isEnabled: Bool) {
        switchNameLabel.textColor = isEnabled ? .white : .gray
        rangePickerView.setEnabled(isEnabled)
        view.isUserInteractionEnabled = isEnabled
    }
    
    func setArrangeable(disabled: Bool) {        
        rangePickerView.view.isUserInteractionEnabled = !disabled
    }
    
    func updateTitle(_ title: String) {
        switchNameLabel.text = title
    }
    
}

extension ArraySwitchControlViewController: RangePickerDataSource {
    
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

extension ArraySwitchControlViewController: RangePickerDelegate {
    
    func rangePickerView(_ rangePicker: RangePickerViewController, didSelectRow row: Int) {
        output.didSelect(index: row)
    }
    
    func rangePickerView(_ rangePicker: RangePickerViewController, willSelectRow row: Int) {
        output.willSelect(index: row)
    }
    
}

extension ArraySwitchControlViewController: UIPickerViewDelegate {
    
    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        output.didSelect(index: row)
    }
    
}
