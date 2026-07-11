//
//  ProSubscriptionService.swift
//  control.camera
//

import Foundation
import StoreKit

struct ProProduct {

    enum Plan: String, CaseIterable {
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
            }
        }

        var title: String {
            switch self {
            case .monthly:
                return "Monthly"
            case .yearly:
                return "Yearly"
            case .lifetime:
                return "Lifetime"
            }
        }
    }

    let plan: Plan
    let displayPrice: String
    let storeProduct: Product
}

protocol ProSubscriptionService: AnyObject {
    /// Cached locally, refreshed from the current entitlements on start
    /// and after every transaction update
    var isProUnlocked: Bool { get }

    /// Called on the main thread whenever the entitlement state changes
    var onEntitlementChange: (() -> Void)? { get set }

    /// Starts the transaction updates listener and refreshes
    /// the entitlement. Call once on app launch
    func start()

    func loadProducts() async throws -> [ProProduct]

    /// Returns true when the purchase succeeded and PRO is unlocked
    func purchase(_ product: ProProduct) async throws -> Bool

    func restorePurchases() async
}

final class ProSubscriptionServiceImplementation: ProSubscriptionService {

    private enum Constants {
        static let unlockedCacheKey = "userDefaultsProUnlockedKey"
    }

    static let `default` = ProSubscriptionServiceImplementation()

    private(set) var isProUnlocked = UserDefaults.standard.bool(forKey: Constants.unlockedCacheKey)

    var onEntitlementChange: (() -> Void)?

    private var updatesTask: Task<Void, Never>?

    func start() {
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
            guard let storeProduct = storeProducts.first(where: { $0.id == plan.productId }) else {
                return nil
            }

            return ProProduct(plan: plan,
                              displayPrice: storeProduct.displayPrice,
                              storeProduct: storeProduct)
        }
    }

    func purchase(_ product: ProProduct) async throws -> Bool {
        let result = try await product.storeProduct.purchase()

        switch result {
        case .success(let verification):
            guard case .verified(let transaction) = verification else {
                return false
            }

            await transaction.finish()
            await refreshEntitlement()

            return isProUnlocked

        case .userCancelled, .pending:
            return false

        @unknown default:
            return false
        }
    }

    func restorePurchases() async {
        // Forces a sync with the App Store, e.g. after a reinstall
        try? await AppStore.sync()
        await refreshEntitlement()
    }

}

private extension ProSubscriptionServiceImplementation {

    func refreshEntitlement() async {
        let identifiers = ProProduct.Plan.allCases.map({ $0.productId })
        var unlocked = false

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  identifiers.contains(transaction.productID),
                  transaction.revocationDate == nil else {
                continue
            }

            unlocked = true
        }

        await set(unlocked: unlocked)
    }

    @MainActor
    func set(unlocked: Bool) {
        let hasChanged = isProUnlocked != unlocked

        isProUnlocked = unlocked
        UserDefaults.standard.set(unlocked, forKey: Constants.unlockedCacheKey)

        if hasChanged {
            onEntitlementChange?()
        }
    }

}
