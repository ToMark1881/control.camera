//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorWireframe.swift
//  control.camera
//

import UIKit

final class PhotoEditorWireframe: BaseWireframe {

    /// - Parameter photoIdentifier: the local identifier of the photo in the library
    func presentIn(_ parent: UIViewController?, photoIdentifier: String, moduleOutput: PhotoEditorModuleOutput?) {
        guard let parent = parent else { return }

        let viewController = createModule(photoIdentifier: photoIdentifier, moduleOutput: moduleOutput)
        presentedViewController = viewController

        // The library stays under the editor in its place
        viewController.modalPresentationStyle = .overFullScreen
        viewController.modalTransitionStyle = .crossDissolve
        parent.present(viewController, animated: true, completion: nil)
    }

    func createModule(photoIdentifier: String, moduleOutput: PhotoEditorModuleOutput?) -> PhotoEditorViewController {
        let view = PhotoEditorViewController()
        let presenter = PhotoEditorPresenter()
        let router = PhotoEditorRouter()
        let builder = MainCameraModulesBuilderImplementation()
        let controlsRouter = MainCameraRouter()
        let pipelineService = CameraPipelineServiceImplementation()
        let photoRenderingService = PhotoRenderingServiceImplementation()
        let previewService = PhotoPreviewServiceImplementation()
        let inputService = PhotoEditingInputServiceImplementation()
        let savingService = PhotoSavingServiceImplementation()

        pipelineService.croppingService = CroppingServiceImplementation()
        pipelineService.colorCorrectionApplyingService = ColorCorrectionApplyingServiceImplementation()
        pipelineService.frameApplyingService = FrameApplyingServiceImplementation()

        photoRenderingService.pipelineService = pipelineService

        previewService.previewView = view.previewView
        previewService.photoRenderingService = photoRenderingService
        previewService.pipelineService = pipelineService

        inputService.controlPhotosStorage = ControlPhotosStorageImplementation.default

        savingService.photoRenderingService = photoRenderingService
        savingService.controlPhotosStorage = ControlPhotosStorageImplementation.default

        controlsRouter.view = view
        builder.router = controlsRouter
        builder.parent = presenter

        presenter.view = view
        presenter.router = router
        presenter.photoIdentifier = photoIdentifier
        presenter.moduleBuilder = builder
        presenter.arrangeService = ControlArrangeServiceImplementation.editor
        presenter.presetMapper = PresetMapperImplementation()
        presenter.presetsStorage = PresetsStorageImplementation.default
        presenter.inputService = inputService
        presenter.previewService = previewService
        presenter.savingService = savingService
        presenter.proSubscriptionService = ProSubscriptionServiceImplementation.default
        presenter.analyticsService = AnalyticsServiceImplementation.default
        presenter.moduleOutput = moduleOutput

        view.output = presenter

        router.output = presenter
        router.view = view

        return view
    }

}
