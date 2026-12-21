//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallRouter.swift
//  control.camera
//

import Foundation
import StoreKit
import UIKit

protocol PaywallRouterInput: AnyObject {
    func presentOfferCodeRedemption()
    func presentAllPlans(origin: PaywallGate?, moduleOutput: PaywallModuleOutput?)
    func openPrivacyPolicy()
    func openTermsOfUse()
}

protocol PaywallRouterOutput: AnyObject {

}

final class PaywallRouter: BaseRouter {

    weak var output: PaywallRouterOutput!
    weak var view: BaseViewControllerProtocol!

}

extension PaywallRouter: PaywallRouterInput {

    // MARK: - Present

    /// Replaces the compact sheet with the full paywall
    func presentAllPlans(origin: PaywallGate?, moduleOutput: PaywallModuleOutput?) {
        guard let parent = view.presentingViewController else { return }

        view.dismiss(animated: true) {
            PaywallWireframe().presentIn(parent, origin: origin, moduleOutput: moduleOutput)
        }
    }

    /// The native App Store sheet. A redeemed offer arrives through
    /// the transaction updates listener of ProSubscriptionService
    func presentOfferCodeRedemption() {
        guard #available(iOS 16.0, *), let scene = view.view.window?.windowScene else {
            SKPaymentQueue.default().presentCodeRedemptionSheet()
            return
        }

        Task { @MainActor in
            do {
                try await AppStore.presentOfferCodeRedeemSheet(in: scene)
            } catch {
                Logger.shared.log(error)
            }
        }
    }

    // MARK: - Open

    func openPrivacyPolicy() {
        open(Constants.privacyPolicyLink)
    }

    func openTermsOfUse() {
        open(Constants.termsOfUseLink)
    }

    // MARK: - Dismiss

}

// MARK: - Private
private extension PaywallRouter {

    enum Constants {
        static let privacyPolicyLink = "https://controlcamera.app/privacy/"
        /// The standard Apple EULA
        static let termsOfUseLink = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
    }

    func open(_ link: String) {
        guard let url = URL(string: link) else { return }

        UIApplication.shared.open(url)
    }

}
