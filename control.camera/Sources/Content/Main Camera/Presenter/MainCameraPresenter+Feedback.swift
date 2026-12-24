//
//  MainCameraPresenter+Feedback.swift
//  control.camera
//

import Foundation

extension MainCameraPresenter {

    private enum Constants {
        /// The library has gone and the user looks at the camera again
        static let feedbackDelay: TimeInterval = 1.0
    }

    /// The best moment to ask: the user has just looked at their photos and
    /// is not shooting yet
    func askForFeedbackIfNeeded() {
        guard isVisitClean, feedbackService.isTimeToAsk, !arrangeService.isArrangeModeActivated else { return }

        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }

            self.router.presentFeedback(moduleOutput: self)
        }

        feedbackWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.feedbackDelay, execute: workItem)
    }

    /// The user is busy again
    func cancelFeedback() {
        feedbackWorkItem?.cancel()
        feedbackWorkItem = nil
    }

    /// Nobody likes a question right after a paywall or a failure
    private var isVisitClean: Bool {
        return [lastPaywallDate, analyticsService.lastErrorDate]
            .compactMap({ $0 })
            .allSatisfy({ $0 < visitStartDate })
    }

}

// MARK: - FeedbackModuleOutput
extension MainCameraPresenter: FeedbackModuleOutput {

    func didSendFeedback() {
        view.showMessage(LS.Camera.feedbackThanks)
    }

}
