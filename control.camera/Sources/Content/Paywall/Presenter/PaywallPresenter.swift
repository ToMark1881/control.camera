//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallPresenter.swift
//  control.camera
//

import Foundation
import StoreKit

final class PaywallPresenter: BasePresenter {

    weak var view: PaywallViewInput!
    var router: PaywallRouterInput!
    var proSubscriptionService: ProSubscriptionService!
    var analyticsService: AnalyticsService!

    weak var moduleOutput: PaywallModuleOutput?

    /// Set when the module is shown as the compact sheet
    var gate: PaywallGate?
    /// The gate of the compact sheet that the full paywall has replaced
    var origin: PaywallGate?

    private var products = [ProProduct]()
    private var selectedPlan = ProProduct.Plan.yearly
    private var isPurchasing = false
    private var isFinished = false
    private var isRedeemingCode = false

    private var selectedProduct: ProProduct? {
        return products.first(where: { $0.plan == selectedPlan }) ?? products.first
    }

}

// MARK: - View - Presenter
extension PaywallPresenter: PaywallViewOutput {

    func onViewDidLoad() {
        reloadUI(statusMessage: "Loading plans...", isInteractionEnabled: false)
        loadProducts()

        // "All plans" continues the visit the compact sheet has started
        if origin == nil {
            analyticsService.track(.paywallShown, parameters: analyticsParameters)
        }

        // Covers what happens outside of this screen's own purchase call:
        // a redeemed offer code, Ask to Buy approval
        proSubscriptionService.onEntitlementChange = { [weak self] in
            guard let self = self, self.proSubscriptionService.isProUnlocked else { return }

            if self.isRedeemingCode, !self.isPurchasing, !self.isFinished {
                self.trackPurchase(plan: "code", result: "redeemed")
            }

            self.finishWithUnlock()
        }
    }

    func didSelectPlan(at index: Int) {
        guard !isPurchasing, let product = products[safe: index] else {
            return
        }

        selectedPlan = product.plan
        reloadUI(statusMessage: nil, isInteractionEnabled: true)
    }

    func onPurchaseTap() {
        guard !isPurchasing, let product = selectedProduct else {
            return
        }

        isPurchasing = true
        reloadUI(statusMessage: "Purchasing...", isInteractionEnabled: false)

        Task { @MainActor [weak self] in
            guard let self = self else { return }

            do {
                let result = try await self.proSubscriptionService.purchase(product)
                self.isPurchasing = false
                self.trackPurchase(of: product, result: result)

                if case .purchased = result, self.proSubscriptionService.isProUnlocked {
                    self.finishWithUnlock()
                } else {
                    self.reloadUI(statusMessage: nil, isInteractionEnabled: true)
                }
            } catch {
                self.isPurchasing = false
                self.trackPurchase(plan: product.plan.rawValue, result: "failed")
                self.reloadUI(statusMessage: "Purchase failed. Try again later.",
                              isInteractionEnabled: true)
            }
        }
    }

    func onRedeemCodeTap() {
        guard !isPurchasing else { return }

        isRedeemingCode = true
        router.presentOfferCodeRedemption()
    }

    func onAllPlansTap() {
        guard !isPurchasing else { return }

        router.presentAllPlans(origin: gate, moduleOutput: moduleOutput)
    }

    func onCloseTap() {
        view.dismiss(animated: true)
    }

    func onPrivacyPolicyTap() {
        router.openPrivacyPolicy()
    }

    func onTermsOfUseTap() {
        router.openTermsOfUse()
    }

    func onRestoreTap() {
        guard !isPurchasing else { return }

        isRedeemingCode = false
        reloadUI(statusMessage: "Restoring...", isInteractionEnabled: false)

        Task { @MainActor [weak self] in
            guard let self = self else { return }

            await self.proSubscriptionService.restorePurchases()

            let isUnlocked = self.proSubscriptionService.isProUnlocked
            self.trackPurchase(plan: "restore", result: isUnlocked ? "restored" : "nothingToRestore")

            if isUnlocked {
                self.finishWithUnlock()
            } else {
                self.reloadUI(statusMessage: "Nothing to restore.",
                              isInteractionEnabled: true)
            }
        }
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
                    self.analyticsService.track(error: .noPlans)
                    self.reloadUI(statusMessage: "Plans are unavailable. Try again later.",
                                  isInteractionEnabled: false)
                    return
                }

                self.reloadUI(statusMessage: nil, isInteractionEnabled: true)
            } catch {
                self.analyticsService.track(error: .noPlans)
                self.reloadUI(statusMessage: "Plans are unavailable. Try again later.",
                              isInteractionEnabled: false)
            }
        }
    }

    func reloadUI(statusMessage: String?, isInteractionEnabled: Bool) {
        let selected = selectedProduct
        let badge = yearlySavingBadge()

        let plans = products.map({ PaywallPlanViewProperties(title: $0.plan.title,
                                                             price: $0.displayPrice,
                                                             period: period(for: $0),
                                                             badge: $0.plan == .yearly ? badge : nil,
                                                             isSelected: $0.plan == selected?.plan) })

        let subtitle = "\(ControlType.proControlTypes.count) PRO controls for your board "
            + "and \(CameraPreset.films.count) film looks, plus every PRO control we add."

        let properties = PaywallViewProperties(gate: gateProperties(),
                                               subtitle: subtitle,
                                               proFeatureTitles: ControlType.proControlTypes.map({ $0.title }) + ["Film Looks"],
                                               plans: plans,
                                               purchaseTitle: selected.map({ purchaseTitle(for: $0) }) ?? "Continue",
                                               legalText: selected.map({ legalText(for: $0) }),
                                               statusMessage: statusMessage,
                                               isInteractionEnabled: isInteractionEnabled)
        view.update(with: properties)
    }

    func period(for product: ProProduct) -> String {
        switch product.plan {
        case .monthly:
            return "per month"
        case .yearly:
            let monthlyPrice = product.storeProduct.price / 12
            return "\(monthlyPrice.formatted(product.storeProduct.priceFormatStyle)) / month"
        case .lifetime:
            return "pay once"
        }
    }

    func purchaseTitle(for product: ProProduct) -> String {
        let action = gate == nil ? "Subscribe" : "Unlock PRO"

        switch product.plan {
        case .monthly:
            return "\(action) — \(product.displayPrice) / month"
        case .yearly:
            return "\(action) — \(product.displayPrice) / year"
        case .lifetime:
            return "Buy once — \(product.displayPrice)"
        }
    }

    func gateProperties() -> PaywallGateViewProperties? {
        guard let gate = gate else { return nil }

        let lifetimePrice = products.first(where: { $0.plan == .lifetime })?.displayPrice
        let allPlansTitle = lifetimePrice.map({ "All plans · Lifetime \($0)" }) ?? "All plans"
        let unlocksSuffix = "and \(CameraPreset.films.count) film looks, plus every PRO control we add."

        switch gate {
        case .control(let type):
            let otherControlsCount = ControlType.proControlTypes.filter({ $0 != type }).count

            return PaywallGateViewProperties(tileTitle: type.title,
                                             title: "\(type.title) is a PRO control",
                                             description: type == .format
                                                ? "Save photos as HEIC, RAW or ProRAW. JPEG stays free."
                                                : "Use it in the camera and on any photo in your library.",
                                             unlocksText: "PRO also unlocks \(otherControlsCount) more controls "
                                                + unlocksSuffix,
                                             allPlansTitle: allPlansTitle)
        case .preset(let film):
            return PaywallGateViewProperties(tileTitle: "Preset",
                                             title: "This preset uses PRO controls",
                                             description: film == nil
                                                ? "It is applied without them until you unlock PRO."
                                                : "A film look is applied after you unlock PRO.",
                                             unlocksText: "PRO unlocks \(ControlType.proControlTypes.count) controls "
                                                + unlocksSuffix,
                                             allPlansTitle: allPlansTitle)
        }
    }

    func legalText(for product: ProProduct) -> String {
        switch product.plan {
        case .monthly:
            return "Renews monthly until cancelled. Cancel anytime in Settings."
        case .yearly:
            return "Billed \(product.displayPrice) yearly, renews until cancelled. Cancel anytime in Settings."
        case .lifetime:
            return "One-time purchase. No subscription, nothing renews."
        }
    }

    /// How much cheaper a year is than twelve monthly payments
    func yearlySavingBadge() -> String? {
        guard let monthlyPrice = products.first(where: { $0.plan == .monthly })?.storeProduct.price,
              let yearlyPrice = products.first(where: { $0.plan == .yearly })?.storeProduct.price,
              monthlyPrice > 0 else {
            return nil
        }

        let saving = 1 - yearlyPrice / (monthlyPrice * 12)
        let percent = Int((NSDecimalNumber(decimal: saving).doubleValue * 100).rounded())

        return percent > 0 ? "SAVE \(percent)%" : nil
    }

    /// What led to the paywall and which of its two screens it is
    var analyticsParameters: [String: String] {
        var parameters = ["screen": gate == nil ? "full" : "sheet"]

        switch gate ?? origin {
        case .control(let type):
            parameters["trigger"] = "control"
            parameters["item"] = type.rawValue
        case .preset(let film):
            parameters["trigger"] = "preset"
            parameters["item"] = film?.rawValue ?? "own"
        case nil:
            parameters["trigger"] = "firstPhoto"
        }

        return parameters
    }

    func trackPurchase(of product: ProProduct, result: ProPurchaseResult) {
        let name: String

        switch result {
        case .purchased(let transaction):
            name = "purchased"
            analyticsService.track(purchase: transaction)
        case .cancelled:
            name = "cancelled"
        case .pending:
            name = "pending"
        case .unverified:
            name = "failed"
        }

        trackPurchase(plan: product.plan.rawValue, result: name)
    }

    func trackPurchase(plan: String, result: String) {
        let parameters = analyticsParameters.merging(["plan": plan, "result": result]) { $1 }
        analyticsService.track(.purchaseFinished, parameters: parameters)
    }

    func finishWithUnlock() {
        // A purchase reports the unlock twice: from its own result
        // and from the entitlement change
        guard !isFinished else { return }

        isFinished = true
        moduleOutput?.didUnlockPro()
        view.dismiss(animated: true)
    }

}
