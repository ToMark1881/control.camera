//
//  AppDelegate.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 02.04.2022.
//

import UIKit

class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        ProSubscriptionServiceImplementation.default.start()
        startAnalytics()
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }

    private func startAnalytics() {
        let analyticsService = AnalyticsServiceImplementation.default
        let arrangeService = ControlArrangeServiceImplementation.default

        analyticsService.proSubscriptionService = ProSubscriptionServiceImplementation.default
        analyticsService.presetsStorage = PresetsStorageImplementation.default
        analyticsService.arrangeService = arrangeService
        arrangeService.analyticsService = analyticsService

        analyticsService.start()
    }

}
