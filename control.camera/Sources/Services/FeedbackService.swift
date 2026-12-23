//
//  FeedbackService.swift
//  control.camera
//

import Foundation

/// Decides when the user may be asked whether they are satisfied with the
/// app. To be used on the main thread
protocol FeedbackService: AnyObject {
    /// The user knows the app well enough and was not asked recently
    var isTimeToAsk: Bool { get }

    /// Counts the days with photos
    func didTakePhoto()
    func didAsk()
    /// The question was closed without an answer
    func didDismissQuestion()
}

final class FeedbackServiceImplementation: FeedbackService {

    enum Constants {
        static let shootingDaysKey = "userDefaultsFeedbackShootingDaysKey"
        static let lastShootingDateKey = "userDefaultsFeedbackLastShootingDateKey"
        static let lastAskedDateKey = "userDefaultsFeedbackLastAskedDateKey"
        static let lastAskedVersionKey = "userDefaultsFeedbackLastAskedVersionKey"
        static let dismissalsKey = "userDefaultsFeedbackDismissalsKey"

        // The numbers to start with: to be compared with the share of
        // dismissed questions in the analytics
        static let minShootingDays = 3
        static let minPhotos = 20
        static let maxDismissals = 2
        static let minInterval: TimeInterval = 120 * 24 * 60 * 60
    }

    // MARK: - Injected

    var controlPhotosStorage: ControlPhotosStorage!

    // MARK: - Private variables

    private let defaults: UserDefaults
    private let version: String
    private let now: () -> Date

    init(defaults: UserDefaults = .standard,
         version: String = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "",
         now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.version = version
        self.now = now
    }

    var isTimeToAsk: Bool {
        guard defaults.integer(forKey: Constants.shootingDaysKey) >= Constants.minShootingDays,
              controlPhotosStorage.identifiers.count >= Constants.minPhotos,
              defaults.integer(forKey: Constants.dismissalsKey) < Constants.maxDismissals else {
            return false
        }

        guard let lastAskedDate = defaults.object(forKey: Constants.lastAskedDateKey) as? Date else { return true }

        return defaults.string(forKey: Constants.lastAskedVersionKey) != version
            && now().timeIntervalSince(lastAskedDate) >= Constants.minInterval
    }

    func didTakePhoto() {
        let date = now()

        if let lastDate = defaults.object(forKey: Constants.lastShootingDateKey) as? Date,
           Calendar.current.isDate(lastDate, inSameDayAs: date) {
            return
        }

        defaults.set(date, forKey: Constants.lastShootingDateKey)
        defaults.set(defaults.integer(forKey: Constants.shootingDaysKey) + 1, forKey: Constants.shootingDaysKey)
    }

    func didAsk() {
        defaults.set(now(), forKey: Constants.lastAskedDateKey)
        defaults.set(version, forKey: Constants.lastAskedVersionKey)
    }

    func didDismissQuestion() {
        defaults.set(defaults.integer(forKey: Constants.dismissalsKey) + 1, forKey: Constants.dismissalsKey)
    }

}
