//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallViewInput.swift
//  control.camera
//

import Foundation

struct PaywallPlanViewProperties {
    let title: String
    let price: String
    let period: String
    let badge: String?
    let isSelected: Bool
}

struct PaywallGateViewProperties {
    let tileTitle: String
    let title: String
    let description: String
    let unlocksText: String
    let allPlansTitle: String
}

struct PaywallViewProperties {
    /// Set only for the compact sheet
    let gate: PaywallGateViewProperties?
    let subtitle: String
    let proControlTitles: [String]
    let plans: [PaywallPlanViewProperties]
    let purchaseTitle: String
    let legalText: String?
    let statusMessage: String?
    let isInteractionEnabled: Bool
}

protocol PaywallViewInput: BaseViewControllerProtocol {
    func update(with properties: PaywallViewProperties)
}
