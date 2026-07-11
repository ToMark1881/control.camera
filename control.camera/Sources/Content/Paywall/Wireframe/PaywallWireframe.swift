//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallWireframe.swift
//  control.camera
//

import Foundation
import UIKit

final class PaywallWireframe: BaseWireframe {

    // The screen is built in code with Auto Layout,
    // so the storyboard overrides are intentionally not provided

    func presentIn(_ parent: UIViewController?,
                   moduleOutput: PaywallModuleOutput? = nil) {
        guard let viewController = self.createModule(moduleOutput: moduleOutput),
              let parent = parent else { return }

        let navigationController = UINavigationController(rootViewController: viewController)
        self.presentedViewController = viewController

        navigationController.modalPresentationStyle = .pageSheet

        if #available(iOS 15.0, *) {
            if let sheet = navigationController.sheetPresentationController {
                sheet.detents = [.large()]
                sheet.prefersGrabberVisible = true
            }
        }

        navigationController.isNavigationBarHidden = true

        parent.present(navigationController, animated: true, completion: nil)
    }

    func createModule(moduleOutput: PaywallModuleOutput?) -> PaywallViewController? {
        let view = PaywallViewController()
        let presenter = PaywallPresenter()
        let router = PaywallRouter()

        presenter.view = view
        presenter.router = router
        presenter.proSubscriptionService = ProSubscriptionServiceImplementation.default
        presenter.moduleOutput = moduleOutput

        view.output = presenter

        router.output = presenter
        router.view = view

        return view
    }

}
