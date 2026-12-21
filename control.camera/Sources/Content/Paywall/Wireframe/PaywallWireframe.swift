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

    /// - Parameter origin: the gate of the compact sheet this screen replaces
    func presentIn(_ parent: UIViewController?,
                   origin: PaywallGate? = nil,
                   moduleOutput: PaywallModuleOutput? = nil) {
        guard let viewController = self.createModule(origin: origin, moduleOutput: moduleOutput),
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

    /// The compact sheet that names the PRO feature the user tried to use
    func presentGateIn(_ parent: UIViewController?,
                       gate: PaywallGate,
                       moduleOutput: PaywallModuleOutput? = nil) {
        guard let parent = parent else { return }

        let viewController = PaywallGateViewController()
        viewController.output = createPresenter(view: viewController, gate: gate, origin: nil, moduleOutput: moduleOutput)
        self.presentedViewController = viewController

        viewController.modalPresentationStyle = .pageSheet

        if let sheet = viewController.sheetPresentationController {
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = Constants.gateCornerRadius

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

    func createModule(origin: PaywallGate? = nil, moduleOutput: PaywallModuleOutput?) -> PaywallViewController? {
        let view = PaywallViewController()
        view.output = createPresenter(view: view, gate: nil, origin: origin, moduleOutput: moduleOutput)

        return view
    }

}

private extension PaywallWireframe {

    enum Constants {
        static let gateCornerRadius: CGFloat = 24.0
    }

    func createPresenter(view: PaywallViewInput,
                         gate: PaywallGate?,
                         origin: PaywallGate?,
                         moduleOutput: PaywallModuleOutput?) -> PaywallPresenter {
        let presenter = PaywallPresenter()
        let router = PaywallRouter()

        presenter.view = view
        presenter.router = router
        presenter.proSubscriptionService = ProSubscriptionServiceImplementation.default
        presenter.moduleOutput = moduleOutput
        presenter.gate = gate
        presenter.origin = origin
        presenter.analyticsService = AnalyticsServiceImplementation.default

        router.output = presenter
        router.view = view

        return presenter
    }

}
