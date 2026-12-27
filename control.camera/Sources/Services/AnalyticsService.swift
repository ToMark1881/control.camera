//
//  AnalyticsService.swift
//  control.camera
//

import StoreKit
import TelemetryDeck
import UIKit

/// Every signal counts against the monthly TelemetryDeck quota, which all
/// apps of the account share. So the list is short on purpose: an event is
/// a summary, its details go into parameters. Sessions and installs are
/// counted by the SDK itself
enum AnalyticsEvent: String {
    case onboardingFinished = "Onboarding.finished"
    /// One visit with at least one photo, see ShootSummary
    case shootFinished = "Shoot.finished"
    /// A saved edit of a photo from the library, see EditSummary
    case editFinished = "Edit.finished"
    /// A control was added to the board or removed from it
    case boardChanged = "Board.changed"
    case paywallShown = "Paywall.shown"
    /// How a purchase, a restore or a redeemed code ended
    case purchaseFinished = "Purchase.finished"
    /// Whether the user is satisfied with the app, see FeedbackReason
    case feedbackFinished = "Feedback.finished"

    /// No more than this many in a session, the rest are dropped
    var sessionCap: Int {
        switch self {
        case .onboardingFinished, .feedbackFinished:
            return 1
        case .shootFinished, .editFinished, .paywallShown:
            return 5
        case .boardChanged, .purchaseFinished:
            return 10
        }
    }
}

/// Never carries the text of an error, only which step failed
enum AnalyticsError: String {
    case captureFailed = "Capture.failed"
    case processingFailed = "Photo.processingFailed"
    case saveFailed = "Photo.saveFailed"
    case editFailed = "Photo.editFailed"
    case editorSaveFailed = "Editor.saveFailed"
    case noPlans = "Store.noPlans"
}

/// Anonymous usage statistics through TelemetryDeck. Never pass photo
/// content, metadata, preset names or anything else the user typed
protocol AnalyticsService: AnyObject {
    /// When something last failed, known even while the analytics is off.
    /// Read it on the main thread
    var lastErrorDate: Date? { get }

    /// Call once on app launch. Does nothing without Secrets.plist
    func start()

    /// Call on the main thread
    func track(_ event: AnalyticsEvent, parameters: [String: String])

    /// Can be called on any thread
    func track(error: AnalyticsError)

    /// A purchase the App Store confirmed, for the SDK's revenue charts
    func track(purchase transaction: Transaction)

    /// Sends what is waiting before the system suspends the app
    func flush()
}

extension AnalyticsService {

    func track(_ event: AnalyticsEvent) {
        track(event, parameters: [:])
    }

}

enum AnalyticsBucket {

    /// Exact counts would only split the charts into a hundred thin lines:
    /// 17 -> "6-20"
    static func string(for value: Int, bounds: [Int]) -> String {
        guard let upper = bounds.first(where: { value <= $0 }) else {
            return "\((bounds.last ?? -1) + 1)+"
        }

        let lower = bounds.last(where: { $0 < upper }).map({ $0 + 1 }) ?? 0

        return lower == upper ? "\(upper)" : "\(lower)-\(upper)"
    }

}

final class AnalyticsServiceImplementation: AnalyticsService {

    private enum Constants {
        static let secretsFile = "Secrets"
        static let appIDKey = "TelemetryDeckAppID"
        static let namespaceKey = "TelemetryDeckNamespace"
        /// The same failure more often than this says nothing new
        static let errorSessionCap = 3
        static let ownPresetsBounds = [0, 3, 10]
        /// The SDK prepares a signal asynchronously before it can be sent
        static let flushDelay: TimeInterval = 0.5
        static let flushDuration: TimeInterval = 5
    }

    static let `default` = AnalyticsServiceImplementation()

    // MARK: - Injected

    var proSubscriptionService: ProSubscriptionService!
    var presetsStorage: PresetsStorage!
    var arrangeService: ControlArrangeService!

    private(set) var lastErrorDate: Date?

    // MARK: - Private

    /// nil until the start: the SDK refuses signals before it
    private var config: TelemetryDeck.Config?
    /// How many of each signal the session has sent
    private var sentCounts = [String: Int]()
    private var countedSessionID: UUID?

    /// What every signal carries, the SDK's own included. The SDK reads it
    /// from whatever thread a signal is made on
    private var userState = [String: String]()
    private let userStateLock = NSLock()

    func start() {
        guard config == nil else { return }

        guard let secrets = Self.secrets, let appID = secrets[Constants.appIDKey], !appID.isEmpty else {
            Logger.shared.log("AnalyticsService: no Secrets.plist, analytics is off")
            return
        }

        refreshUserState()

        let namespace = secrets[Constants.namespaceKey].flatMap({ $0.isEmpty ? nil : $0 })
        let config = TelemetryDeck.Config(appID: appID, namespace: namespace)
        config.defaultParameters = { [weak self] in self?.currentUserState ?? [:] }

        // The SDK itself marks Debug builds as test ones
        if Self.isTestEnvironment {
            config.testMode = true
        }

        // The launch argument `-analytics.log YES` prints every signal
        if UserDefaults.standard.bool(forKey: "analytics.log") {
            config.logHandler = LogHandler(logLevel: .debug) { _, message in print("Analytics |", message) }
        }

        TelemetryDeck.initialize(config: config)
        self.config = config
    }

    func track(_ event: AnalyticsEvent, parameters: [String: String]) {
        guard config != nil, isUnderCap(event.rawValue, cap: event.sessionCap) else { return }

        refreshUserState()
        TelemetryDeck.signal(event.rawValue, parameters: parameters)
    }

    func track(error: AnalyticsError) {
        DispatchQueue.main.async {
            self.lastErrorDate = Date()

            guard self.config != nil,
                  self.isUnderCap(error.rawValue, cap: Constants.errorSessionCap) else {
                return
            }

            TelemetryDeck.errorOccurred(id: error.rawValue)
        }
    }

    func track(purchase transaction: Transaction) {
        guard config != nil else { return }

        TelemetryDeck.purchaseCompleted(transaction: transaction)
    }

    func flush() {
        guard config != nil else { return }

        var taskID = UIBackgroundTaskIdentifier.invalid
        let finish = {
            guard taskID != .invalid else { return }

            UIApplication.shared.endBackgroundTask(taskID)
            taskID = .invalid
        }
        taskID = UIApplication.shared.beginBackgroundTask(expirationHandler: finish)

        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.flushDelay) {
            TelemetryDeck.requestImmediateSync()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.flushDuration, execute: finish)
    }

}

private extension AnalyticsServiceImplementation {

    var currentUserState: [String: String] {
        userStateLock.lock()
        defer { userStateLock.unlock() }

        return userState
    }

    func refreshUserState() {
        let isOnTrial = proSubscriptionService.isOnTrial
        let state = [
            "Camera.isPro": isOnTrial ? "trial" : "\(proSubscriptionService.isProUnlocked)",
            "Camera.ownPresets": AnalyticsBucket.string(for: presetsStorage.presets.count,
                                                        bounds: Constants.ownPresetsBounds),
            "Camera.isBoardCustomized": "\(arrangeService.isCustomized)"
        ]

        userStateLock.lock()
        defer { userStateLock.unlock() }

        userState = state
    }

    /// The SDK begins a new session on launch and after five minutes in the
    /// background, and the counts begin anew with it
    func isUnderCap(_ name: String, cap: Int) -> Bool {
        if countedSessionID != config?.sessionID {
            countedSessionID = config?.sessionID
            sentCounts = [:]
        }

        guard sentCounts[name, default: 0] < cap else { return false }

        sentCounts[name, default: 0] += 1
        return true
    }

    /// The ID ships inside every build anyway, the file only keeps it
    /// out of the repository
    static var secrets: [String: String]? {
        guard let url = Bundle.main.url(forResource: Constants.secretsFile, withExtension: "plist") else {
            return nil
        }

        return NSDictionary(contentsOf: url) as? [String: String]
    }

    /// Our own runs must not land among the real users: the simulator,
    /// TestFlight and the Staging app, which is always built with DEBUG
    static var isTestEnvironment: Bool {
        #if DEBUG || targetEnvironment(simulator)
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }

}
