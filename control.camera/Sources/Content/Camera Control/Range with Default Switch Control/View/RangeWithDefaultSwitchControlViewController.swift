//  VIPER Template created by Vladyslav Vdovychenko
//  
//  RangeWithDefaultSwitchControlViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

class RangeWithDefaultSwitchControlViewController: RangePickerSwitchControlViewController {
    
    //MARK: - Injected
    
    var output: RangeWithDefaultSwitchControlViewOutputProtocol!
    

    // MARK: - Private variables
    
    private var rangeData: [String] = [String]()
    private var elementHeight: CGFloat?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        output.onViewDidLoad()
        setupDoubleTapGesture()
        rangePickerView.setAccessibleReset({ [weak self] in self?.onDoubleTap() })
    }
    
    override func setupUI() {
        super.setupUI()
        
        rangePickerView.delegate = self
        rangePickerView.dataSource = self
        
        arrangeButton.addAction(UIAction { [weak self] _ in self?.output.onArrangeButtonTap() }, for: .touchUpInside)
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

extension RangeWithDefaultSwitchControlViewController: RangeWithDefaultSwitchControlViewInputProtocol {
    
    func update(with props: RangeWithDefaultSwitchViewProps) {
        setTitle(props.title)
        rangeData = props.array
        elementHeight = props.elementHeight
        
        rangePickerView.isPanDirectionInverted = props.isPanDirectionInverted
        rangePickerView.setDefaultValue(props.defaultValue, isPresented: props.isDefaultValuePresented)
        
        if let index = props.selectedIndex {
            rangePickerView.selectRow(at: index)
        }
    }
    
    func setEnabled(_ isEnabled: Bool) {
        switchNameLabel.textColor = isEnabled ? .white : .gray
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
        setTitle(title)
    }

    func updateDefaultValue(_ value: String) {
        rangePickerView.updateDefaultValue(value)
    }
    
}

extension RangeWithDefaultSwitchControlViewController: RangePickerDataSource {
    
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

extension RangeWithDefaultSwitchControlViewController: RangePickerDelegate {
    
    func rangePickerView(_ rangePicker: RangePickerViewController, didSelectRow row: Int) {
        output.didSelect(index: row)
    }
    
    func rangePickerView(_ rangePicker: RangePickerViewController, willSelectRow row: Int) {
        output.willSelect(index: row)
    }
    
}
