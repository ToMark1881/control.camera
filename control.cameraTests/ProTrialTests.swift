//
//  ProTrialTests.swift
//  control.cameraTests
//

import StoreKitTest
import XCTest
@testable import control_camera

final class ProTrialTests: XCTestCase {

    private let suiteName = "ProTrialTests"
    private let trialId = ProProduct.Plan.trial.productId
    private var defaults: UserDefaults!
    private var session: SKTestSession!

    override func setUp() async throws {
        try await super.setUp()

        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)

        let configurationURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("control.camera/Configuration.storekit")
        session = try SKTestSession(contentsOf: configurationURL)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
    }

    /// The first launch of the app on a new simulator does not see the test session
    /// and works with the real App Store, where nothing may be bought
    private func skipWithoutTestStore() async throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("The test needs iOS 17") }

        session.storefront = "ISL"
        guard await waitUntil({ await Storefront.current?.countryCode == "ISL" }) else {
            throw XCTSkip("The app does not see the test session, run the test again")
        }

        let isEmpty = await waitUntil {
            for await _ in Transaction.currentEntitlements { return false }
            return true
        }
        XCTAssertTrue(isEmpty, "The transactions of the previous test")
    }

    /// The app sees the changes of the test session with a delay
    private func waitUntil(_ condition: () async -> Bool) async -> Bool {
        for _ in 0..<30 {
            if await condition() { return true }

            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        return false
    }

    override func tearDown() {
        session?.clearTransactions()
        defaults.removePersistentDomain(forName: suiteName)

        super.tearDown()
    }

    func testStateDependsOnTheEndDate() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)

        XCTAssertEqual(ProTrialState(endDate: nil, now: date), .available)
        XCTAssertEqual(ProTrialState(endDate: date.addingTimeInterval(1), now: date), .active)
        XCTAssertEqual(ProTrialState(endDate: date, now: date), .ended)
    }

    func testDaysLeftCountTheCurrentDay() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let day: TimeInterval = 24 * 60 * 60

        XCTAssertEqual(ProTrialState.daysLeft(until: date.addingTimeInterval(1), now: date), 1)
        XCTAssertEqual(ProTrialState.daysLeft(until: date.addingTimeInterval(day), now: date), 1)
        XCTAssertEqual(ProTrialState.daysLeft(until: date.addingTimeInterval(day + 1), now: date), 2)
        XCTAssertEqual(ProTrialState.daysLeft(until: date.addingTimeInterval(7 * day), now: date), 7)
        XCTAssertEqual(ProTrialState.daysLeft(until: date.addingTimeInterval(7 * day + 5), now: date), 7, "The clock is behind")
    }

    /// PRO is open during the trial, but only a purchase may finish the visit to the paywall
    func testPaidPlanCanBeBoughtDuringTheTrial() async throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("The test needs iOS 17") }

        try await skipWithoutTestStore()

        _ = try await session.buyProduct(identifier: trialId)
        let service = makeService()
        let isOnTrial = await waitUntil {
            await service.refreshEntitlement()
            return service.isOnTrial
        }
        XCTAssertTrue(isOnTrial)
        XCTAssertEqual(service.trialDaysLeft, 7)

        let output = PaywallModuleOutputStub()
        let view = PaywallViewStub()
        let presenter = PaywallPresenter()
        presenter.view = view
        presenter.proSubscriptionService = service
        presenter.analyticsService = AnalyticsServiceImplementation.default
        presenter.moduleOutput = output
        await MainActor.run { presenter.onViewDidLoad() }

        let areLoaded = await waitUntil { view.properties?.isInteractionEnabled == true }
        XCTAssertTrue(areLoaded)
        XCTAssertEqual(view.properties?.plans.map({ $0.title }),
                       [LS.Paywall.monthly, LS.Paywall.yearly, LS.Paywall.lifetime])
        XCTAssertEqual(view.properties?.subtitle, LS.Paywall.trialActiveSubtitle(days: 7))

        await MainActor.run { presenter.onRestoreTap() }
        let isNothingRestored = await waitUntil { view.properties?.statusMessage == LS.Paywall.nothingToRestore }
        XCTAssertTrue(isNothingRestored)
        XCTAssertEqual(output.unlocksCount, 0)

        // Not through the presenter: Ask to Buy and redeemed codes come the same way
        let notification = expectation(forNotification: .proEntitlementDidChange, object: service)
        _ = try await session.buyProduct(identifier: ProProduct.Plan.lifetime.productId)
        let isBought = await waitUntil {
            await service.refreshEntitlement()
            return !service.isOnTrial
        }
        await fulfillment(of: [notification], timeout: 1)

        XCTAssertTrue(isBought)
        XCTAssertTrue(service.isProUnlocked)
        XCTAssertNil(service.trialDaysLeft)
        XCTAssertEqual(output.unlocksCount, 1)
    }

    func testTrialUnlocksProAndIsOfferedOnce() async throws {
        try await skipWithoutTestStore()

        let service = makeService()
        await service.refreshEntitlement()
        XCTAssertFalse(service.isProUnlocked)

        let products = try await service.loadProducts()
        XCTAssertEqual(products.map({ $0.plan }), [.trial, .monthly, .yearly, .lifetime])

        let trial = try XCTUnwrap(products.first(where: { $0.plan == .trial }))
        XCTAssertEqual(trial.storeProduct.price, 0)
        _ = try await service.purchase(trial)

        XCTAssertTrue(service.isProUnlocked)
        XCTAssertTrue(service.isOnTrial)
        XCTAssertTrue(makeService().isProUnlocked, "The next launch, before the App Store answers")

        let plansAfterStart = try await service.loadProducts().map({ $0.plan })
        XCTAssertFalse(plansAfterStart.contains(.trial))
    }

    func testOldTrialDoesNotUnlockPro() async throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("The test needs iOS 17") }

        try await skipWithoutTestStore()

        let eightDaysAgo = Date().addingTimeInterval(-8 * 24 * 60 * 60)
        _ = try await session.buyProduct(identifier: trialId, options: [.purchaseDate(eightDaysAgo)])

        let service = makeService()
        let isTrialEnded = await waitUntil {
            await service.refreshEntitlement()
            return service.trialState == .ended
        }

        XCTAssertTrue(isTrialEnded)
        XCTAssertFalse(service.isProUnlocked)

        _ = try await session.buyProduct(identifier: ProProduct.Plan.lifetime.productId)
        let isUnlocked = await waitUntil {
            await service.refreshEntitlement()
            return service.isProUnlocked
        }

        XCTAssertTrue(isUnlocked)
        XCTAssertFalse(service.isOnTrial)
    }

    func testCachedTrialEndsWithoutTheAppStore() {
        defaults.set(Date().addingTimeInterval(-1), forKey: "userDefaultsProTrialEndKey")
        XCTAssertFalse(makeService().isProUnlocked)

        defaults.set(Date().addingTimeInterval(60), forKey: "userDefaultsProTrialEndKey")
        XCTAssertTrue(makeService().isProUnlocked)
    }

    private func makeService() -> ProSubscriptionServiceImplementation {
        return ProSubscriptionServiceImplementation(defaults: defaults)
    }

}

private final class PaywallViewStub: BaseViewController, PaywallViewInput {

    private(set) var properties: PaywallViewProperties?

    func update(with properties: PaywallViewProperties) {
        self.properties = properties
    }

}

private final class PaywallModuleOutputStub: PaywallModuleOutput {

    private(set) var unlocksCount = 0

    func didUnlockPro() {
        unlocksCount += 1
    }

}
