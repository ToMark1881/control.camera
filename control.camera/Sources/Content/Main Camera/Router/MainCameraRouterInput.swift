//  VIPER Template created by Vladyslav Vdovychenko
//  
//  MainCameraRouterInput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

protocol MainCameraRouterInputProtocol: AnyObject {
    func presentControlsList(moduleInput: inout ControlsListModuleInput?,
                             moduleOutput: ControlsListModuleOutput)
    
    func setupLightControl(for view: UIView,
                           moduleInput: inout SimpleSwitchControlModuleInput?,
                           moduleOutput: SwitchControlModuleOutput)
    
    func setupFormControl(for view: UIView,
                          moduleInput: inout ArraySwitchControlModuleInput?,
                          moduleOutput: SwitchControlModuleOutput)
    
    func setupDeviceControl(for view: UIView,
                            moduleInput: inout ArraySwitchControlModuleInput?,
                            moduleOutput: SwitchControlModuleOutput)
    
    func setupZoomControl(for view: UIView,
                          moduleInput: inout RangeSwitchControlModuleInput?,
                          moduleOutput: SwitchControlModuleOutput)
    
    func setupFocusControl(for view: UIView,
                           moduleInput: inout RangeWithDefaultSwitchControlModuleInput?,
                           moduleOutput: SwitchControlModuleOutput)
    
    func setupExposureControl(for view: UIView,
                              moduleInput: inout ArrayWithDefaultSwitchControlModuleInput?,
                              moduleOutput: SwitchControlModuleOutput)
    
    func setupISOControl(for view: UIView,
                         moduleInput: inout ArrayWithDefaultSwitchControlModuleInput?,
                         moduleOutput: SwitchControlModuleOutput)
    
    func setupWhiteBalanceControl(for view: UIView,
                                  moduleInput: inout RangeWithDefaultSwitchControlModuleInput?,
                                  moduleOutput: SwitchControlModuleOutput)
    
    func setupWhiteBalancePresetControl(for view: UIView,
                                        moduleInput: inout ArrayWithDefaultSwitchControlModuleInput?,
                                        moduleOutput: SwitchControlModuleOutput)
    
    func setupUIControl(for view: UIView,
                        moduleInput: inout SimpleSwitchControlModuleInput?,
                        moduleOutput: SwitchControlModuleOutput)
    
    func setupLibraryControl(for view: UIView,
                             moduleInput: inout ActionSwitchControlModuleInput?,
                             moduleOutput: SwitchControlModuleOutput)
    
    func setupArrangeControl(for view: UIView,
                             moduleInput: inout ActionSwitchControlModuleInput?,
                             moduleOutput: SwitchControlModuleOutput)
    
    func setupFormatControl(for view: UIView,
                            moduleInput: inout ArraySwitchControlModuleInput?,
                            moduleOutput: SwitchControlModuleOutput)

    func setupFrameControl(for view: UIView,
                           moduleInput: inout RangeWithDefaultSwitchControlModuleInput?,
                           moduleOutput: SwitchControlModuleOutput)

    func setupBorderColorControl(for view: UIView,
                                 moduleInput: inout ArraySwitchControlModuleInput?,
                                 moduleOutput: SwitchControlModuleOutput)

    func setupNoiseControl(for view: UIView,
                           moduleInput: inout RangeWithDefaultSwitchControlModuleInput?,
                           moduleOutput: SwitchControlModuleOutput)

    func setupColorCorrectionControl(for view: UIView,
                                     moduleInput: inout RangeWithDefaultSwitchControlModuleInput?,
                                     moduleOutput: SwitchControlModuleOutput)

    func setupBlackWhiteControl(for view: UIView,
                                moduleInput: inout SimpleSwitchControlModuleInput?,
                                moduleOutput: SwitchControlModuleOutput)

    func setupSavePresetControl(for view: UIView,
                                moduleInput: inout ActionSwitchControlModuleInput?,
                                moduleOutput: SwitchControlModuleOutput)

    func setupSelectPresetControl(for view: UIView,
                                  moduleInput: inout ArraySwitchControlModuleInput?,
                                  moduleOutput: SwitchControlModuleOutput)

    func setupManagePresetsControl(for view: UIView,
                                   moduleInput: inout ActionSwitchControlModuleInput?,
                                   moduleOutput: SwitchControlModuleOutput)

    func presentManagePresets(moduleOutput: ManagePresetsModuleOutput)

    func presentPaywall(gate: PaywallGate, moduleOutput: PaywallModuleOutput)

    func presentFullPaywall(moduleOutput: PaywallModuleOutput?)
    /// Nothing else is open over the camera
    var canPresentPaywall: Bool { get }

    func presentLibrary(origin: LibraryOrigin?, moduleOutput: LibraryModuleOutput)

    func presentFeedback(moduleOutput: FeedbackModuleOutput)
    
    func setupEmptyControl(for view: UIView,
                           moduleInput: inout SwitchControlModuleInput?,
                           moduleOutput: SwitchControlModuleOutput)
}
