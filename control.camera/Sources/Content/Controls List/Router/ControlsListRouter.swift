//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ControlsListRouter.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import Foundation
import UIKit

final class ControlsListRouter: BaseRouter {

    weak var output: ControlsListRouterOutput!
    weak var view: BaseViewControllerProtocol!

    private lazy var paywallWireframe = { PaywallWireframe() }()

}

extension ControlsListRouter: ControlsListRouterInput {

    // MARK: - Present

    func presentPaywall(gate: PaywallGate, moduleOutput: PaywallModuleOutput) {
        guard !paywallWireframe.isShowed else { return }

        paywallWireframe.presentGateIn(view, gate: gate, moduleOutput: moduleOutput)
    }

    // MARK: - Dismiss

}


