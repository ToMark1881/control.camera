//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorModuleOutput.swift
//  control.camera
//

import Foundation

protocol PhotoEditorModuleOutput: AnyObject {
    /// The editor is about to close
    /// - Parameter isCopy: the photo with this identifier is a new one
    func didSavePhoto(with identifier: String, isCopy: Bool)
}
