//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryRouterInput.swift
//  control.camera
//

import UIKit

protocol LibraryRouterInput: AnyObject {
    func openApplicationSettings()
    func presentPhotoEditor(forPhotoWith identifier: String, moduleOutput: PhotoEditorModuleOutput?)
    func presentShareSheet(for fileURL: URL, from sourceView: UIView?)
    func dismiss(completion: @escaping () -> Void)
}
