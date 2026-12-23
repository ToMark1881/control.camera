//
//  FeedbackTests.swift
//  control.cameraTests
//

import StoreKit
import XCTest
@testable import control_camera

final class FeedbackTests: XCTestCase {

    private let suiteName = "FeedbackTests"
    private let day: TimeInterval = 24 * 60 * 60
    private let photosStorage = PhotosStorageStub()
    private var defaults: UserDefaults!
    private var date = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() {
        super.setUp()

        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)

        super.tearDown()
    }

    // MARK: - When to ask

    func testAsksAfterThreeDaysAndTwentyPhotos() {
        let service = makeService()
        setPhotosCount(20)

        service.didTakePhoto()
        service.didTakePhoto()
        date += day
        service.didTakePhoto()
        XCTAssertFalse(service.isTimeToAsk, "Two days, however many photos")

        date += day
        service.didTakePhoto()
        XCTAssertTrue(service.isTimeToAsk)

        setPhotosCount(19)
        XCTAssertFalse(service.isTimeToAsk)
    }

    func testAsksAgainOnlyInAnotherVersionAndAfterTheInterval() {
        makeUserReady()
        makeService(version: "1.1").didAsk()

        date += 119 * day
        XCTAssertFalse(makeService(version: "1.2").isTimeToAsk)

        date += day
        XCTAssertFalse(makeService(version: "1.1").isTimeToAsk)
        XCTAssertTrue(makeService(version: "1.2").isTimeToAsk)
    }

    func testNeverAsksAfterTwoDismissals() {
        makeUserReady()
        let service = makeService()

        service.didDismissQuestion()
        XCTAssertTrue(service.isTimeToAsk)

        service.didDismissQuestion()
        XCTAssertFalse(service.isTimeToAsk)
    }

    // MARK: - What is sent

    func testYesAsksForReview() {
        let module = makeModule()
        module.presenter.onYesTap()

        XCTAssertEqual(module.analytics.sent, [["answer": "yes"]])
        XCTAssertEqual(module.router.reviewRequestsCount, 1)
    }

    func testReasonsAreSentWithoutReviewRequest() {
        let module = makeModule()
        module.presenter.onNoTap()
        module.presenter.onReasonTap(at: 0)
        module.presenter.onReasonTap(at: 1)
        module.presenter.onReasonTap(at: 4)
        module.presenter.onReasonTap(at: 1)
        XCTAssertTrue(module.analytics.sent.isEmpty)

        module.presenter.onSendTap()

        XCTAssertEqual(module.analytics.sent,
                       [["answer": "no", "reason.photoQuality": "true", "reason.price": "true"]])
        XCTAssertEqual(module.router.reviewRequestsCount, 0)
    }

    func testReasonsThatWereNotSentStayWithTheUser() {
        let module = makeModule()
        module.presenter.onNoTap()
        module.presenter.onReasonTap(at: 0)
        module.presenter.onDismissed()

        XCTAssertEqual(module.analytics.sent, [["answer": "no"]])
        XCTAssertEqual(defaults.integer(forKey: FeedbackServiceImplementation.Constants.dismissalsKey), 0)
    }

    func testClosedQuestionCountsAsDismissed() {
        let module = makeModule()
        module.presenter.onCloseTap()

        XCTAssertEqual(module.analytics.sent, [["answer": "dismissed"]])
        XCTAssertEqual(defaults.integer(forKey: FeedbackServiceImplementation.Constants.dismissalsKey), 1)
    }

}

private extension FeedbackTests {

    struct Module {
        let presenter: FeedbackPresenter
        let view: ViewStub
        let router: RouterStub
        let analytics: AnalyticsStub
    }

    func makeService(version: String = "1.1") -> FeedbackServiceImplementation {
        let service = FeedbackServiceImplementation(defaults: defaults, version: version, now: { self.date })
        service.controlPhotosStorage = photosStorage

        return service
    }

    func makeModule() -> Module {
        let module = Module(presenter: FeedbackPresenter(), view: ViewStub(), router: RouterStub(), analytics: AnalyticsStub())
        module.presenter.view = module.view
        module.presenter.router = module.router
        module.presenter.analyticsService = module.analytics
        module.presenter.feedbackService = makeService()
        module.presenter.onViewDidLoad()

        return module
    }

    func makeUserReady() {
        setPhotosCount(20)
        defaults.set(3, forKey: FeedbackServiceImplementation.Constants.shootingDaysKey)
    }

    func setPhotosCount(_ count: Int) {
        photosStorage.identifiers = Set((0..<count).map({ "\($0)" }))
    }

}

private final class PhotosStorageStub: ControlPhotosStorage {
    var identifiers = Set<String>()
    let needsRestoring = false

    func add(_ identifier: String, presetName: String?) {}
    func presetName(ofPhotoWith identifier: String) -> String? { return nil }
    func finishRestoring(with foundIdentifiers: Set<String>) {}
}

private final class ViewStub: BaseViewController, FeedbackViewInput {
    func setup(with props: FeedbackViewProps) {}
}

private final class RouterStub: FeedbackRouterInput {
    private(set) var reviewRequestsCount = 0

    func dismissAndRequestReview() { reviewRequestsCount += 1 }
    func dismiss(completion: (() -> Void)?) { completion?() }
}

private final class AnalyticsStub: AnalyticsService {
    let lastErrorDate: Date? = nil
    private(set) var sent = [[String: String]]()

    func start() {}
    func track(_ event: AnalyticsEvent, parameters: [String: String]) { sent.append(parameters) }
    func track(error: AnalyticsError) {}
    func track(purchase transaction: Transaction) {}
    func flush() {}
}
