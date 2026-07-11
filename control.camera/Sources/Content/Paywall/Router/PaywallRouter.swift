//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallRouter.swift
//  control.camera
//

import Foundation
import UIKit

protocol PaywallRouterInput: AnyObject {

}

protocol PaywallRouterOutput: AnyObject {

}

final class PaywallRouter: BaseRouter {

    weak var output: PaywallRouterOutput!
    weak var view: BaseViewControllerProtocol!

}

extension PaywallRouter: PaywallRouterInput {

    // MARK: - Present

    // MARK: - Dismiss

}
