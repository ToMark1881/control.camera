//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackWireframe.swift
//  control.camera
//

import UIKit

final class FeedbackWireframe: BaseWireframe {

    func presentIn(_ parent: UIViewController?,
                   moduleOutput: FeedbackModuleOutput? = nil) {
        guard let parent = parent else { return }

        let viewController = createModule(moduleOutput: moduleOutput)
        presentedViewController = viewController

        viewController.modalPresentationStyle = .pageSheet
        viewController.presentationController?.delegate = viewController

        if let sheet = viewController.sheetPresentationController {
            sheet.preferredCornerRadius = Constants.cornerRadius

            if #available(iOS 16.0, *) {
                sheet.detents = [.custom { [weak viewController] _ in
                    viewController?.preferredSheetHeight
                }]
            } else {
                sheet.detents = [.medium(), .large()]
            }
        }

        parent.present(viewController, animated: true, completion: nil)
    }

    func createModule(moduleOutput: FeedbackModuleOutput?) -> FeedbackViewController {
        let view = FeedbackViewController()
        let presenter = FeedbackPresenter()
        let router = FeedbackRouter()
        let feedbackService = FeedbackServiceImplementation()

        feedbackService.controlPhotosStorage = ControlPhotosStorageImplementation.default

        presenter.view = view
        presenter.router = router
        presenter.feedbackService = feedbackService
        presenter.analyticsService = AnalyticsServiceImplementation.default
        presenter.moduleOutput = moduleOutput

        view.output = presenter

        router.output = presenter
        router.view = view

        return view
    }

}

private extension FeedbackWireframe {

    enum Constants {
        static let cornerRadius: CGFloat = 20.0
    }

}
