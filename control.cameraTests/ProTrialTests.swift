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
