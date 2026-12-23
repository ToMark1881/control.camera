//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackRouter.swift
//  control.camera
//

import StoreKit
import UIKit

final class FeedbackRouter: BaseRouter {

    // MARK: - Injected

    weak var output: FeedbackRouterOutput!
    weak var view: BaseViewControllerProtocol!

}

// MARK: - FeedbackRouterInput
extension FeedbackRouter: FeedbackRouterInput {

    func dismissAndRequestReview() {
        // The closed sheet has no window any more
        let scene = view.view.window?.windowScene

        dismiss {
            guard let scene = scene else { return }

            Task { @MainActor in
                if #available(iOS 16.0, *) {
                    AppStore.requestReview(in: scene)
                } else {
                    SKStoreReviewController.requestReview(in: scene)
                }
            }
        }
    }

    func dismiss(completion: (() -> Void)?) {
        view.dismiss(animated: true, completion: completion)
    }

}
