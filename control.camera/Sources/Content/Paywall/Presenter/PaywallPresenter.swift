//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallPresenter.swift
//  control.camera
//

import Foundation

final class PaywallPresenter: BasePresenter {

    weak var view: PaywallViewInput!
    var router: PaywallRouterInput!
    var proSubscriptionService: ProSubscriptionService!

    weak var moduleOutput: PaywallModuleOutput?

    private var products = [ProProduct]()
    private var isPurchasing = false

}

// MARK: - View - Presenter
extension PaywallPresenter: PaywallViewOutput {

    func onViewDidLoad() {
        reloadUI(statusMessage: "Loading plans...", isInteractionEnabled: false)
        loadProducts()
    }

    func didSelectPlan(at index: Int) {
        guard !isPurchasing, let product = products[safe: index] else {
            return
        }

        isPurchasing = true
        reloadUI(statusMessage: "Purchasing...", isInteractionEnabled: false)

        Task { @MainActor [weak self] in
            guard let self = self else { return }

            do {
                let isUnlocked = try await self.proSubscriptionService.purchase(product)
                self.isPurchasing = false

                if isUnlocked {
                    self.finishWithUnlock()
                } else {
                    self.reloadUI(statusMessage: nil, isInteractionEnabled: true)
                }
            } catch {
                self.isPurchasing = false
                self.reloadUI(statusMessage: "Purchase failed. Try again later.",
                              isInteractionEnabled: true)
            }
        }
    }

    func onRestoreTap() {
        guard !isPurchasing else { return }

        reloadUI(statusMessage: "Restoring...", isInteractionEnabled: false)

        Task { @MainActor [weak self] in
            guard let self = self else { return }

            await self.proSubscriptionService.restorePurchases()

            if self.proSubscriptionService.isProUnlocked {
                self.finishWithUnlock()
            } else {
                self.reloadUI(statusMessage: "Nothing to restore.",
                              isInteractionEnabled: true)
            }
        }
    }

    func onCloseTap() {
        view.dismiss(animated: true)
    }

}

// MARK: - Router - Presenter
extension PaywallPresenter: PaywallRouterOutput {

}

private extension PaywallPresenter {

    func loadProducts() {
        Task { @MainActor [weak self] in
            guard let self = self else { return }

            do {
                self.products = try await self.proSubscriptionService.loadProducts()

                guard !self.products.isEmpty else {
                    self.reloadUI(statusMessage: "Plans are unavailable. Try again later.",
                                  isInteractionEnabled: false)
                    return
                }

                self.reloadUI(statusMessage: nil, isInteractionEnabled: true)
            } catch {
                self.reloadUI(statusMessage: "Plans are unavailable. Try again later.",
                              isInteractionEnabled: false)
            }
        }
    }

    func reloadUI(statusMessage: String?, isInteractionEnabled: Bool) {
        let plans = products.map({ PaywallPlanViewProperties(title: $0.plan.title,
                                                             price: $0.displayPrice) })

        let properties = PaywallViewProperties(plans: plans,
                                               statusMessage: statusMessage,
                                               isInteractionEnabled: isInteractionEnabled)
        view.update(with: properties)
    }

    func finishWithUnlock() {
        moduleOutput?.didUnlockPro()
        view.dismiss(animated: true)
    }

}
