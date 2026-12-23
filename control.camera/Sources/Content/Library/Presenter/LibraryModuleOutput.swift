//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryModuleOutput.swift
//  control.camera
//

import Foundation

protocol LibraryModuleOutput: AnyObject {
    /// - Parameter isGoodVisit: the user has seen a photo of their own shot
    /// with the app, and nothing has failed
    func didCloseLibrary(isGoodVisit: Bool)
}
