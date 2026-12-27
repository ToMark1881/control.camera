//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryRouter.swift
//  control.camera
//

import UIKit

final class LibraryRouter: BaseRouter {

    // MARK: - Injected

    weak var output: LibraryRouterOutput!
    weak var view: BaseViewControllerProtocol!

    // MARK: - Private

    private lazy var photoEditorWireframe = { PhotoEditorWireframe() }()

}

// MARK: - LibraryRouterInput
extension LibraryRouter: LibraryRouterInput {

    func openApplicationSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }

        UIApplication.shared.open(url)
    }

    func presentPhotoEditor(forPhotoWith identifier: String, moduleOutput: PhotoEditorModuleOutput?) {
        photoEditorWireframe.presentIn(view, photoIdentifier: identifier, moduleOutput: moduleOutput)
    }

    func presentShareSheet(for fileURL: URL, from sourceView: UIView?) {
        let viewController = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
        // The photo is already in the library
        viewController.excludedActivityTypes = [.saveToCameraRoll]
        viewController.overrideUserInterfaceStyle = .dark
        // A wide screen shows it as a popover
        viewController.popoverPresentationController?.sourceView = sourceView ?? view.view
        view.present(viewController, animated: true)
    }

    /// The screen has already animated itself away
    func dismiss(completion: @escaping () -> Void) {
        view.dismiss(animated: false, completion: completion)
    }

}
