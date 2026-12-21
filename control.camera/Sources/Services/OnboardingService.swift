//
//  OnboardingService.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 16.04.2024.
//

import Foundation

protocol OnboardingService {
    var isOnboarded: Bool { get }

    /// The paywall offered once after the first captured photo
    var isFirstPhotoPaywallShown: Bool { get set }
    
    func mark()
    func reset()
}

class OnboardingServiceImplementation: OnboardingService {
    
    enum Constants {
        static let onboardingKey = "onboardingKey"
        static let firstPhotoPaywallKey = "firstPhotoPaywallKey"
    }
    
    var isOnboarded: Bool {
        return UserDefaults.standard.bool(forKey: Constants.onboardingKey)
    }
    
    var isFirstPhotoPaywallShown: Bool {
        get {
            return UserDefaults.standard.bool(forKey: Constants.firstPhotoPaywallKey)
        }
        set {
            UserDefaults.standard.setValue(newValue, forKey: Constants.firstPhotoPaywallKey)
        }
    }

    func mark() {
        UserDefaults.standard.setValue(true, forKey: Constants.onboardingKey)
    }
    
    func reset() {
        UserDefaults.standard.removeObject(forKey: Constants.onboardingKey)
        UserDefaults.standard.removeObject(forKey: Constants.firstPhotoPaywallKey)
    }
    
}
