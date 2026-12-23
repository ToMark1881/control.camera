//  VIPER Template created by Vladyslav Vdovychenko
//  
//  RootRouter.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 30.08.2022.
//

import Foundation
import UIKit

class RootRouter: BaseRouter {
    
    // MARK: - Injected
    weak var output: RootRouterOutputProtocol!
    weak var view: BaseViewControllerProtocol!
    
    private lazy var onboardingWireframe = { OnboardingWireframe() }()
    private lazy var mainCameraWireframe = { MainCameraWireframe() }()
    
}

extension RootRouter: RootRouterInputProtocol {
    
    // MARK: - Present
    
    func presentOnboarding(with moduleOutput: OnboardingModuleOutput) {
        onboardingWireframe.presentIn(view,
                                      moduleOutput: moduleOutput)
    }
    
    func presentMainCamera(animated: Bool) {
        mainCameraWireframe.presentIn(view, animated: animated)
    }
    
}
