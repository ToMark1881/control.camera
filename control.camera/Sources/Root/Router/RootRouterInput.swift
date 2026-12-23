//  VIPER Template created by Vladyslav Vdovychenko
//  
//  RootRouterInput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 30.08.2022.
//

import Foundation

protocol RootRouterInputProtocol: AnyObject {
    func presentOnboarding(with moduleOutput: OnboardingModuleOutput)
    func presentMainCamera(animated: Bool)
}
