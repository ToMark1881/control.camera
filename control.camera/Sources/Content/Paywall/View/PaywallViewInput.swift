//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallViewInput.swift
//  control.camera
//

import Foundation

struct PaywallPlanViewProperties {
    let title: String
    let price: String
}

struct PaywallViewProperties {
    let plans: [PaywallPlanViewProperties]
    let statusMessage: String?
    let isInteractionEnabled: Bool
}

protocol PaywallViewInput: BaseViewControllerProtocol {
    func update(with properties: PaywallViewProperties)
}
