//  VIPER Template created by Vladyslav Vdovychenko
//  
//  RootWireframe.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 30.08.2022.
//

import Foundation
import UIKit

class RootWireframe: BaseWireframe {
    
    func pushFrom(_ parent: UINavigationController?,
                  moduleInput: inout RootModuleInput?,
                  moduleOutput: RootModuleOutput? = nil) {
        guard let viewController = self.createModule(moduleInput: &moduleInput,
                                                     moduleOutput: moduleOutput),
              let parent = parent else { return }
        
        self.presentedViewController = viewController
        parent.pushViewController(viewController, animated: true)
    }
    
    func presentIn(_ parent: UIViewController?,
                   moduleInput: inout RootModuleInput?,
                   moduleOutput: RootModuleOutput? = nil) {
        guard let viewController = self.createModule(moduleInput: &moduleInput,
                                                     moduleOutput: moduleOutput),
              let parent = parent else { return }
        
        let navigationController = UINavigationController(rootViewController: viewController)
        self.presentedViewController = viewController
        
        navigationController.modalPresentationStyle = .fullScreen
        parent.present(navigationController, animated: true, completion: nil)
    }
    
    func createModule(moduleInput: inout RootModuleInput?,
                      moduleOutput: RootModuleOutput?) -> RootViewController? {
        let view = RootViewController()
        let presenter = RootPresenter()
        let router = RootRouter()
        let onboardingService = OnboardingServiceImplementation()
        
        presenter.view = view
        presenter.router = router
        presenter.onboardingService = onboardingService
        presenter.analyticsService = AnalyticsServiceImplementation.default
        
        view.output = presenter
        router.output = presenter
        
        router.view = view
        presenter.moduleOutput = moduleOutput
        
        moduleInput = presenter
        
        return view
    }
    
}
