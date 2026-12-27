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
    private var isOpenedOnTrial = false

    /// During the trial PRO is open already, and only a purchase finishes the visit
    private var isUnlocked: Bool {
        return proSubscriptionService.isProUnlocked && !(isOpenedOnTrial && proSubscriptionService.isOnTrial)
    }

    private var selectedProduct: ProProduct? {
        return products.first(where: { $0.plan == selectedPlan }) ?? products.first
    }

}

// MARK: - View - Presenter
extension PaywallPresenter: PaywallViewOutput {

    func onViewDidLoad() {
        isOpenedOnTrial = proSubscriptionService.isOnTrial

        reloadUI(statusMessage: LS.Paywall.loading, isInteractionEnabled: false)
        loadProducts()

        // "All plans" continues the visit the compact sheet has started
        if origin == nil {
            analyticsService.track(.paywallShown, parameters: analyticsParameters)
        }

        // Covers what happens outside of this screen's own purchase call:
        // a redeemed offer code, Ask to Buy approval
        proSubscriptionService.onEntitlementChange = { [weak self] in
            guard let self = self, self.isUnlocked else { return }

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
        reloadUI(statusMessage: LS.Paywall.purchasing, isInteractionEnabled: false)

        Task { @MainActor [weak self] in
            guard let self = self else { return }

            do {
                let result = try await self.proSubscriptionService.purchase(product)
                self.isPurchasing = false
                self.trackPurchase(of: product, result: result)

                if case .purchased = result, self.isUnlocked {
                    self.finishWithUnlock()
                } else {
                    // After a reinstall the App Store returns the old trial, which may be over
                    self.removeTrialIfUnavailable()
                    self.reloadUI(statusMessage: nil, isInteractionEnabled: true)
                }
            } catch {
                self.isPurchasing = false
                self.trackPurchase(plan: product.plan.rawValue, result: "failed")
                self.reloadUI(statusMessage: LS.Paywall.purchaseFailed,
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
        reloadUI(statusMessage: LS.Paywall.restoring, isInteractionEnabled: false)

        Task { @MainActor [weak self] in
            guard let self = self else { return }

            await self.proSubscriptionService.restorePurchases()

            let isUnlocked = self.isUnlocked
            self.trackPurchase(plan: "restore", result: isUnlocked ? "restored" : "nothingToRestore")

            if isUnlocked {
                self.finishWithUnlock()
            } else {
                self.reloadUI(statusMessage: LS.Paywall.nothingToRestore,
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
                self.removeTrialIfUnavailable()

                if self.products.contains(where: { $0.plan == .trial }) {
                    self.selectedPlan = .trial
                }

                guard !self.products.isEmpty else {
                    self.analyticsService.track(error: .noPlans)
                    self.reloadUI(statusMessage: LS.Paywall.plansUnavailable,
                                  isInteractionEnabled: false)
                    return
                }

                self.reloadUI(statusMessage: nil, isInteractionEnabled: true)
            } catch {
                self.analyticsService.track(error: .noPlans)
                self.reloadUI(statusMessage: LS.Paywall.plansUnavailable,
                              isInteractionEnabled: false)
            }
        }
    }

    /// The trial has to say what PRO costs after it, so it needs the prices of all plans
    func removeTrialIfUnavailable() {
        guard proSubscriptionService.trialState != .available || trialLegalText() == nil else { return }

        products.removeAll(where: { $0.plan == .trial })

        if selectedPlan == .trial {
            selectedPlan = .yearly
        }
    }

    func reloadUI(statusMessage: String?, isInteractionEnabled: Bool) {
        let selected = selectedProduct
        let badge = yearlySavingBadge()

        let plans = products.map({ PaywallPlanViewProperties(title: $0.plan.title,
                                                             price: $0.displayPrice,
                                                             period: period(for: $0),
                                                             badge: $0.plan == .yearly ? badge : nil,
                                                             isSelected: $0.plan == selected?.plan,
                                                             isWide: $0.plan == .trial) })

        let properties = PaywallViewProperties(gate: gateProperties(),
                                               subtitle: subtitle(),
                                               proFeatureTitles: ControlType.proControlTypes.map({ $0.title }) + [LS.Paywall.filmLooks],
                                               plans: plans,
                                               purchaseTitle: selected.map({ purchaseTitle(for: $0) }) ?? LS.Paywall.continueTitle,
                                               legalText: selected.flatMap({ legalText(for: $0) }),
                                               statusMessage: statusMessage,
                                               isInteractionEnabled: isInteractionEnabled)
        view.update(with: properties)
    }

    func subtitle() -> String {
        if isTrialEnded {
            return LS.Paywall.trialEndedSubtitle
        }

        if let daysLeft = proSubscriptionService.trialDaysLeft {
            return LS.Paywall.trialActiveSubtitle(days: daysLeft)
        }

        return LS.Paywall.subtitle(controls: ControlType.proControlTypes.count, films: CameraPreset.films.count)
    }

    func period(for product: ProProduct) -> String {
        switch product.plan {
        case .trial:
            return LS.Paywall.noSubscription
        case .monthly:
            return LS.Paywall.perMonth
        case .yearly:
            let monthlyPrice = product.storeProduct.price / 12
            return LS.Paywall.pricePerMonth(price: monthlyPrice.formatted(product.storeProduct.priceFormatStyle))
        case .lifetime:
            return LS.Paywall.payOnce
        }
    }

    func purchaseTitle(for product: ProProduct) -> String {
        let price = product.displayPrice

        switch product.plan {
        case .trial:
            return LS.Paywall.startTrial
        case .monthly:
            return gate == nil ? LS.Paywall.subscribeMonthly(price: price) : LS.Paywall.unlockMonthly(price: price)
        case .yearly:
            return gate == nil ? LS.Paywall.subscribeYearly(price: price) : LS.Paywall.unlockYearly(price: price)
        case .lifetime:
            return LS.Paywall.buyOnce(price: price)
        }
    }

    func gateProperties() -> PaywallGateViewProperties? {
        guard let gate = gate else { return nil }

        let lifetimePrice = products.first(where: { $0.plan == .lifetime })?.displayPrice
        let allPlansTitle = lifetimePrice.map(LS.Paywall.allPlansLifetime) ?? LS.Paywall.allPlans
        let filmsCount = CameraPreset.films.count

        switch gate {
        case .control(let type):
            let otherControlsCount = ControlType.proControlTypes.filter({ $0 != type }).count

            return PaywallGateViewProperties(tileTitle: type.title,
                                             title: LS.Paywall.gateControlTitle(control: type.title),
                                             description: type == .format
                                                ? LS.Paywall.gateFormatText
                                                : LS.Paywall.gateControlText,
                                             unlocksText: LS.Paywall.gateUnlocksMore(controls: otherControlsCount, films: filmsCount),
                                             allPlansTitle: allPlansTitle)
        case .preset(let film):
            return PaywallGateViewProperties(tileTitle: ControlType.selectPreset.title,
                                             title: LS.Paywall.gatePresetTitle,
                                             description: film == nil
                                                ? LS.Paywall.gatePresetText
                                                : LS.Paywall.gateFilmText,
                                             unlocksText: LS.Paywall.gateUnlocks(controls: ControlType.proControlTypes.count,
                                                                                    films: filmsCount),
                                             allPlansTitle: allPlansTitle)
        }
    }

    /// The visit began because of the end of the trial, not of a PRO control
    var isTrialEnded: Bool {
        return gate == nil && origin == nil && proSubscriptionService.trialState == .ended
    }

    func trialLegalText() -> String? {
        let price = { (plan: ProProduct.Plan) in
            self.products.first(where: { $0.plan == plan })?.displayPrice
        }

        guard let monthly = price(.monthly), let yearly = price(.yearly), let lifetime = price(.lifetime) else {
            return nil
        }

        return LS.Paywall.legalTrial(monthly: monthly, yearly: yearly, lifetime: lifetime)
    }

    func legalText(for product: ProProduct) -> String? {
        switch product.plan {
        case .trial:
            return trialLegalText()
        case .monthly:
            return LS.Paywall.legalMonthly
        case .yearly:
            return LS.Paywall.legalYearly(price: product.displayPrice)
        case .lifetime:
            return LS.Paywall.legalLifetime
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

        return percent > 0 ? LS.Paywall.saving(percent: percent) : nil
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
            parameters["trigger"] = isOpenedOnTrial ? "trial" : isTrialEnded ? "trialEnd" : "firstPhoto"
        }

        return parameters
    }

    func trackPurchase(of product: ProProduct, result: ProPurchaseResult) {
        let name: String

        switch result {
        case .purchased(let transaction):
            name = "purchased"

            if product.plan != .trial {
                analyticsService.track(purchase: transaction)
            }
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
