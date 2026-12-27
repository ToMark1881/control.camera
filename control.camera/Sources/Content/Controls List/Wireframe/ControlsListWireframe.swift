//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ControlsListWireframe.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import Foundation
import UIKit

final class ControlsListWireframe: BaseWireframe {
    
    func pushFrom(_ parent: UINavigationController?,
                  moduleInput: inout ControlsListModuleInput?,
                  moduleOutput: ControlsListModuleOutput? = nil) {
        guard let viewController = self.createModule(moduleInput: &moduleInput,
                                                     moduleOutput: moduleOutput),
              let parent = parent else { return }
        
        self.presentedViewController = viewController
        parent.pushViewController(viewController, animated: true)
    }
    
    /// - Parameter arrangeService: the board the list is for
    /// - Parameter excludedControls: the ones that board can not have
    func presentIn(_ parent: UIViewController?,
                   moduleInput: inout ControlsListModuleInput?,
                   moduleOutput: ControlsListModuleOutput? = nil,
                   arrangeService: ControlArrangeService = ControlArrangeServiceImplementation.default,
                   excludedControls: [ControlType] = []) {
        guard let viewController = self.createModule(moduleInput: &moduleInput,
                                                     moduleOutput: moduleOutput,
                                                     arrangeService: arrangeService,
                                                     excludedControls: excludedControls),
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
    
    func createModule(moduleInput: inout ControlsListModuleInput?,
                      moduleOutput: ControlsListModuleOutput?,
                      arrangeService: ControlArrangeService = ControlArrangeServiceImplementation.default,
                      excludedControls: [ControlType] = []) -> ControlsListViewController? {
        let view = ControlsListViewController()
        let presenter = ControlsListPresenter()
        let router = ControlsListRouter()
        let dataSource = TableViewDataSource()
        let builder = ControlsListViewModelBuilderImplementation()
        
        presenter.view = view
        presenter.router = router
        presenter.builder = builder
        presenter.arrangeService = arrangeService
        presenter.excludedControls = excludedControls
        presenter.proSubscriptionService = ProSubscriptionServiceImplementation.default
        
        view.output = presenter
        view.dataSource = dataSource
        
        router.output = presenter
        
        router.view = view
        presenter.moduleOutput = moduleOutput
                
        moduleInput = presenter
        
        return view
    }
    
}
