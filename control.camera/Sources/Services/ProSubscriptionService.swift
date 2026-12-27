//
//  ProSubscriptionService.swift
//  control.camera
//

import StoreKit
import UIKit

struct ProProduct {

    enum Plan: String, CaseIterable {
        /// A free one-time purchase: the App Store keeps its date, so the trial
        /// can not be started again after a reinstall
        case trial
        case monthly
        case yearly
        case lifetime

        var productId: String {
            switch self {
            case .monthly:
                return "tomark.controlcamera.pro.monthly"
            case .yearly:
                return "tomark.controlcamera.pro.yearly"
            case .lifetime:
                return "tomark.controlcamera.pro.lifetime"
            case .trial:
                return "tomark.controlcamera.pro.trial.7days"
            }
        }

        var title: String {
            switch self {
            case .monthly:
                return LS.Paywall.monthly
            case .yearly:
                return LS.Paywall.yearly
            case .lifetime:
                return LS.Paywall.lifetime
            case .trial:
                return LS.Paywall.trial
            }
        }
    }

    let plan: Plan
    let displayPrice: String
    let storeProduct: Product
}

enum ProTrialState {
    case available
    case active
    case ended

    /// The texts of the paywall and the name of the product say 7 days too
    static let days = 7
    static let duration = TimeInterval(days) * secondsInDay

    private static let secondsInDay: TimeInterval = 24 * 60 * 60

    // ponytail: trusts the clock of the device, a server date is needed to stop those who turn it back
    init(endDate: Date?, now: Date = Date()) {
        guard let endDate = endDate else {
            self = .available
            return
        }

        self = now < endDate ? .active : .ended
    }

    static func daysLeft(until endDate: Date, now: Date = Date()) -> Int {
        // The clock of the device can be behind the App Store
        return min(days, Int((endDate.timeIntervalSince(now) / secondsInDay).rounded(.up)))
    }
}

enum ProPurchaseResult {
    case purchased(Transaction)
    case cancelled
    /// Waits for an approval, e.g. Ask to Buy
    case pending
    case unverified
}

extension Notification.Name {
    /// Posted on the main thread whenever the entitlement state changes.
    /// `onEntitlementChange` belongs to the open paywall, this one is for the rest
    static let proEntitlementDidChange = Notification.Name("proEntitlementDidChange")
}

protocol ProSubscriptionService: AnyObject {
    /// Bought or on trial. Cached locally, refreshed from the current entitlements
    /// on start, on return to the app and after every transaction update.
    /// So a trial never ends in the middle of a shoot
    var isProUnlocked: Bool { get }

    var trialState: ProTrialState { get }

    /// PRO is open only because of the trial
    var isOnTrial: Bool { get }

    /// The current day counts too. nil when PRO is not on trial
    var trialDaysLeft: Int? { get }

    /// Called on the main thread whenever the entitlement state changes
    var onEntitlementChange: (() -> Void)? { get set }

    /// Starts the transaction updates listener and refreshes
    /// the entitlement. Call once on app launch
    func start()

    /// The trial is among them only while it can be started
    func loadProducts() async throws -> [ProProduct]

    /// The entitlement is already refreshed when a purchase is returned
    func purchase(_ product: ProProduct) async throws -> ProPurchaseResult

    func restorePurchases() async
}

final class ProSubscriptionServiceImplementation: ProSubscriptionService {

    private enum Constants {
        /// Only what was bought, the trial has a date of its own
        static let unlockedCacheKey = "userDefaultsProUnlockedKey"
        static let trialEndCacheKey = "userDefaultsProTrialEndKey"
    }

    static let `default` = ProSubscriptionServiceImplementation()

    private(set) var isProUnlocked: Bool

    var trialState: ProTrialState {
        return ProTrialState(endDate: trialEndDate)
    }

    var isOnTrial: Bool {
        return trialState == .active && !isBought
    }

    var trialDaysLeft: Int? {
        guard isOnTrial else { return nil }

        return trialEndDate.map({ ProTrialState.daysLeft(until: $0) })
    }

    var onEntitlementChange: (() -> Void)?

    private let defaults: UserDefaults
    private var trialEndDate: Date?
    private var isBought: Bool {
        return defaults.bool(forKey: Constants.unlockedCacheKey)
    }
    private var updatesTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let trialEndDate = defaults.object(forKey: Constants.trialEndCacheKey) as? Date
        self.trialEndDate = trialEndDate
        self.isProUnlocked = defaults.bool(forKey: Constants.unlockedCacheKey)
            || ProTrialState(endDate: trialEndDate) == .active
    }

    func start() {
        // The end of the trial is not a transaction, nothing else reports it
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(applicationWillEnterForeground),
                                               name: UIApplication.willEnterForegroundNotification,
                                               object: nil)

        // Handles renewals, refunds, Ask to Buy approvals and purchases
        // made on other devices
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }

                await self?.refreshEntitlement()
            }
        }

        Task { [weak self] in
            await self?.refreshEntitlement()
        }
    }

    func loadProducts() async throws -> [ProProduct] {
        let identifiers = ProProduct.Plan.allCases.map({ $0.productId })
        let storeProducts = try await Product.products(for: identifiers)

        return ProProduct.Plan.allCases.compactMap { plan in
            guard plan != .trial || trialState == .available,
                  let storeProduct = storeProducts.first(where: { $0.id == plan.productId }) else {
                return nil
            }

            return ProProduct(plan: plan,
                              displayPrice: storeProduct.displayPrice,
                              storeProduct: storeProduct)
        }
    }

    func purchase(_ product: ProProduct) async throws -> ProPurchaseResult {
        let result = try await product.storeProduct.purchase()

        switch result {
        case .success(let verification):
            guard case .verified(let transaction) = verification else {
                return .unverified
            }

            await transaction.finish()
            await refreshEntitlement()

            return .purchased(transaction)

        case .userCancelled:
            return .cancelled

        case .pending:
            return .pending

        @unknown default:
            return .unverified
        }
    }

    func restorePurchases() async {
        // Forces a sync with the App Store, e.g. after a reinstall
        try? await AppStore.sync()
        await refreshEntitlement()
    }

}

extension ProSubscriptionServiceImplementation {

    @objc private func applicationWillEnterForeground() {
        Task { [weak self] in
            await self?.refreshEntitlement()
        }
    }

    func refreshEntitlement() async {
        var isBought = false
        var trialEndDate: Date?

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  let plan = ProProduct.Plan.allCases.first(where: { $0.productId == transaction.productID }),
                  transaction.revocationDate == nil else {
                continue
            }

            if plan == .trial {
                trialEndDate = transaction.originalPurchaseDate.addingTimeInterval(ProTrialState.duration)
            } else {
                isBought = true
            }
        }

        await set(isBought: isBought, trialEndDate: trialEndDate)
    }

    @MainActor
    private func set(isBought: Bool, trialEndDate: Date?) {
        let unlocked = isBought || ProTrialState(endDate: trialEndDate) == .active
        // PRO bought during the trial was open before too
        let hasChanged = isProUnlocked != unlocked || self.isBought != isBought

        self.trialEndDate = trialEndDate
        isProUnlocked = unlocked
        defaults.set(isBought, forKey: Constants.unlockedCacheKey)
        defaults.set(trialEndDate, forKey: Constants.trialEndCacheKey)

        if hasChanged {
            onEntitlementChange?()
            NotificationCenter.default.post(name: .proEntitlementDidChange, object: self)
        }
    }

}
