//  VIPER Template created by Vladyslav Vdovychenko
//  
//  RootPresenter.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 30.08.2022.
//

import Foundation

class RootPresenter: BasePresenter {
    
    // MARK: - Injected
    
    weak var view: RootViewInputProtocol!
    var router: RootRouterInputProtocol!
    weak var moduleOutput: RootModuleOutput?
    
    var onboardingService: OnboardingService!
    var analyticsService: AnalyticsService!
    
}

// MARK: - Module Input
extension RootPresenter: RootModuleInput {
    
}

// MARK: - View - Presenter
extension RootPresenter: RootViewOutputProtocol {
    
    func onFirstAppearance() {
        // The camera must open at once: only the first launch shows
        // the logo animation, before the onboarding
        if onboardingService.isOnboarded {
            router.presentMainCamera(animated: false)
        } else {
            view.playLogoAnimation()
        }
    }

    func didFinishLogoAnimation() {
        router.presentOnboarding(with: self)
    }
    
}

// MARK: - Router - Presenter
extension RootPresenter: RootRouterOutputProtocol {
    
}

extension RootPresenter: OnboardingModuleOutput {
    
    func didFinishOnboarding() {
        onboardingService.mark()
        analyticsService.track(.onboardingFinished)
        
        router.presentMainCamera(animated: true)
    }
    
}
