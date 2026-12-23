//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackPresenter.swift
//  control.camera
//

import Foundation

final class FeedbackPresenter: BasePresenter {

    // MARK: - Injected

    weak var view: FeedbackViewInput!
    var router: FeedbackRouterInput!
    var feedbackService: FeedbackService!
    var analyticsService: AnalyticsService!

    weak var moduleOutput: FeedbackModuleOutput?

    // MARK: - Private variables

    private let reasons = FeedbackReason.allCases
    private var selectedReasons = Set<FeedbackReason>()
    private var isAskingForReasons = false

    enum Answer: String {
        case yes
        case no
        case dismissed
    }

}

// MARK: - FeedbackViewOutput
extension FeedbackPresenter: FeedbackViewOutput {

    func onViewDidLoad() {
        feedbackService.didAsk()
        reloadUI()
    }

    func onYesTap() {
        track(.yes)
        router.dismissAndRequestReview()
    }

    func onNoTap() {
        isAskingForReasons = true
        reloadUI()
    }

    func onReasonTap(at index: Int) {
        guard let reason = reasons[safe: index] else { return }

        if selectedReasons.remove(reason) == nil {
            selectedReasons.insert(reason)
        }

        reloadUI()
    }

    func onSendTap() {
        track(.no)
        router.dismiss { [weak moduleOutput] in
            moduleOutput?.didSendFeedback()
        }
    }

    func onCloseTap() {
        onDismissed()
        router.dismiss(completion: nil)
    }

    func onDismissed() {
        // "Not really" is an answer even without the reasons. The ones that
        // were picked but not sent stay with the user
        if isAskingForReasons {
            selectedReasons.removeAll()
            track(.no)
        } else {
            feedbackService.didDismissQuestion()
            track(.dismissed)
        }
    }

}

// MARK: - FeedbackModuleInput
extension FeedbackPresenter: FeedbackModuleInput {

}

// MARK: - FeedbackRouterOutput
extension FeedbackPresenter: FeedbackRouterOutput {

}

// MARK: - Private
private extension FeedbackPresenter {

    func reloadUI() {
        let props: FeedbackViewProps

        if isAskingForReasons {
            let reasonProps = reasons.map({ FeedbackReasonViewProps(title: $0.title,
                                                                    isSelected: selectedReasons.contains($0)) })
            props = FeedbackViewProps(title: "What gets in the way?",
                                      subtitle: "Pick any. Your picks are sent anonymously.",
                                      reasons: reasonProps,
                                      isSendEnabled: !selectedReasons.isEmpty)
        } else {
            props = FeedbackViewProps(title: "Is Control working well for you?",
                                      subtitle: "Your answer helps us decide what to fix first.",
                                      reasons: nil,
                                      isSendEnabled: false)
        }

        view.setup(with: props)
    }

    /// One event for the whole question. Every reason is a parameter of its
    /// own: TelemetryDeck can not split a list into its items
    func track(_ answer: Answer) {
        var parameters = ["answer": answer.rawValue]

        for reason in selectedReasons {
            parameters["reason.\(reason.rawValue)"] = "true"
        }

        analyticsService.track(.feedbackFinished, parameters: parameters)
        analyticsService.flush()
    }

}
