//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryWireframe.swift
//  control.camera
//

import UIKit

final class LibraryWireframe: BaseWireframe {

    // The screen is built in code with EZLayout,
    // so the storyboard overrides are intentionally not provided

    /// - Parameter origin: nil when the library is opened from anywhere but the dock
    func presentIn(_ parent: UIViewController?,
                   origin: LibraryOrigin?,
                   moduleOutput: LibraryModuleOutput? = nil) {
        guard let parent = parent else { return }

        let viewController = createModule(origin: origin, moduleOutput: moduleOutput)
        presentedViewController = viewController

        // The camera stays visible under the photo while it is dragged down.
        // The screen animates its appearance itself
        viewController.modalPresentationStyle = .overFullScreen
        parent.present(viewController, animated: false, completion: nil)
    }

    func createModule(origin: LibraryOrigin?, moduleOutput: LibraryModuleOutput?) -> LibraryViewController {
        let view = LibraryViewController()
        let presenter = LibraryPresenter()
        let router = LibraryRouter()
        let photoLibraryService = PhotoLibraryServiceImplementation()

        presenter.view = view
        presenter.router = router
        presenter.photoLibraryService = photoLibraryService
        presenter.moduleOutput = moduleOutput

        photoLibraryService.output = presenter
        photoLibraryService.controlPhotosStorage = ControlPhotosStorageImplementation.default

        view.output = presenter
        view.origin = origin

        router.output = presenter
        router.view = view

        return view
    }

}
