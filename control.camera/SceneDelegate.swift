//
//  SceneDelegate.swift
//  control.camera
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let rootWireframe = RootWireframe()
        var input: RootModuleInput?
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = rootWireframe.createModule(moduleInput: &input,
                                                               moduleOutput: nil)
        window.makeKeyAndVisible()
        self.window = window
    }

}
