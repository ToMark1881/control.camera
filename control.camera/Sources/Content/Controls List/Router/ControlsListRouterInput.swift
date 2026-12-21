//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ControlsListRouterInput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import Foundation
import UIKit

protocol ControlsListRouterInput: AnyObject {
    func presentPaywall(gate: PaywallGate, moduleOutput: PaywallModuleOutput)
}


