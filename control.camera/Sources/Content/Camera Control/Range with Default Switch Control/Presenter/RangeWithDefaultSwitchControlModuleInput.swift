//  VIPER Template created by Vladyslav Vdovychenko
//  
//  RangeWithDefaultSwitchControlModuleInput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import Foundation

protocol RangeWithDefaultSwitchControlModuleInput: BasePresenter, SwitchControlModuleInput {
    /// Replaces the text of the default value, e.g. with what the camera
    /// currently chooses by itself
    func updateDefaultValue(_ value: String)
}
