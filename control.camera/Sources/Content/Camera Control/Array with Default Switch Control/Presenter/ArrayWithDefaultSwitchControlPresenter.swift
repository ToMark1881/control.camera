//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ArrayWithDefaultSwitchControlPresenter.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import Foundation

class ArrayWithDefaultSwitchControlPresenter: BasePresenter {
    
    // MARK: - Injected
    
    weak var view: ArrayWithDefaultSwitchControlViewInputProtocol!
    var router: ArrayWithDefaultSwitchControlRouterInputProtocol!
    weak var moduleOutput: SwitchControlModuleOutput?
    
    var switchControl: CameraControl!
    
    private var controlValue: ArrayWithDefaultControlValue {
        guard case let .arrayWithDefault(value) = switchControl.valueType else {
            fatalError("Wrong CameraControlValueType")
        }
        
        return value
    }
    
    private var controlIndex: Int!

    /// Shown instead of the default value of the control
    private var liveDefaultValue: String?
}

// MARK: - Module Input
extension ArrayWithDefaultSwitchControlPresenter: ArrayWithDefaultSwitchControlModuleInput {
    
    func setControl(index: Int) {
        controlIndex = index
    }
    
    func setArrangeModeActive(_ isActive: Bool) {
        if switchControl.couldBeArranged {
            view.setArrangeModeActive(isActive)
        }
        
        if switchControl.shouldBeBlockedDuringArrangement {
            view.setArrangeable(disabled: isActive)
        }
    }
    
    func setupSwitch(for control: CameraControl) {
        guard case .arrayWithDefault = control.valueType else {
            fatalError("Wrong CameraControlValueType")
        }
        
        if let preselectedIndex = control.defaultIndex {
            view.preselect(index: preselectedIndex)
        }
        
        switchControl = control
        reloadView()
        
        moduleOutput?.didChangeSwitch(for: switchControl)
    }
    
    func updateSwitch(for control: CameraControl) {
        guard case .arrayWithDefault = control.valueType else {
            fatalError("Wrong CameraControlValueType")
        }
        
        switchControl = control
        reloadView()
        
        moduleOutput?.didChangeSwitch(for: switchControl)
    }
    
    func setEnabled(_ isEnabled: Bool) {
        view.setEnabled(isEnabled)
    }

    func setValueHighlighted(_ isHighlighted: Bool) {
        view.setValueHighlighted(isHighlighted)
    }
    
    func updateTitle(_ title: String) {
        view.updateTitle(title)
    }

    func updateDefaultValue(_ value: String) {
        liveDefaultValue = value
        view?.updateDefaultValue(value)
    }
    
}

// MARK: - View - Presenter
extension ArrayWithDefaultSwitchControlPresenter: ArrayWithDefaultSwitchControlViewOutputProtocol {
    
    func onViewDidLoad() {}
    
    func onDoubleTap() {
        let rangeControlValue = ArrayControlValue(array: controlValue.array.array, selected: nil)
        let arrayWithDefaultValue = ArrayWithDefaultControlValue(defaultValue: controlValue.defaultValue,
                                                                 array: rangeControlValue)
        switchControl.valueType = .arrayWithDefault(arrayWithDefaultValue)
        moduleOutput?.didChangeSwitch(for: switchControl)
        reloadView()
        view.reactOnControlChange()
    }
    
    func didSelect(index: Range<Int>.Index) {
        guard !switchControl.isLightControl else {
            return
        }
        
        let selectedValue = controlValue.array.array[index]
        let arrayControlValue = ArrayControlValue(array: controlValue.array.array,
                                                  selected: selectedValue)
        
        let arrayWithDefaultValue = ArrayWithDefaultControlValue(defaultValue: controlValue.defaultValue,
                                                                 array: arrayControlValue)
        
        switchControl.valueType = .arrayWithDefault(arrayWithDefaultValue)
        moduleOutput?.didChangeSwitch(for: switchControl)
    }
    
    func willSelect(index: Range<Int>.Index) {
        guard switchControl.isLightControl else {
            return
        }
        
        let selectedValue = controlValue.array.array[index]
        
        let arrayControlValue = ArrayControlValue(array: controlValue.array.array,
                                                  selected: selectedValue)
        
        let arrayWithDefaultValue = ArrayWithDefaultControlValue(defaultValue: controlValue.defaultValue,
                                                                 array: arrayControlValue)
        
        switchControl.valueType = .arrayWithDefault(arrayWithDefaultValue)
        moduleOutput?.didChangeSwitch(for: switchControl)
    }
    
    func onArrangeButtonTap() {
        moduleOutput?.onArrangeButtonTap(on: controlIndex)
    }
    
}

// MARK: - Router - Presenter
extension ArrayWithDefaultSwitchControlPresenter: ArrayWithDefaultSwitchControlRouterOutputProtocol {
    
}

private extension ArrayWithDefaultSwitchControlPresenter {
    
    func reloadView() {
        let selectedIndex = controlValue.array.array.firstIndex(where: { $0 == controlValue.array.selected })
        let arrayOfStrings = controlValue.array.array.map(switchControl.controlType.title(ofValue:))
        
        let props: ArrayWithDefaultSwitchViewProps = .init(title: switchControl.title,
                                                           array: arrayOfStrings,
                                                           selectedIndex: selectedIndex,
                                                           elementHeight: switchControl.elementHeight,
                                                           isDefaultValuePresented: controlValue.isDefaultSelected,
                                                           defaultValue: liveDefaultValue ?? switchControl.controlType.title(ofValue: controlValue.defaultValue),
                                                           isPanDirectionInverted: switchControl.isPanDirectionInverted)
        view?.update(with: props)
    }
    
}
