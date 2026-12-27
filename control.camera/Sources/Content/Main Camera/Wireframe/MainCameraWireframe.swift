//  VIPER Template created by Vladyslav Vdovychenko
//  
//  MainCameraWireframe.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import Foundation
import UIKit

class MainCameraWireframe: BaseWireframe {
    
    func pushFrom(_ parent: UINavigationController?,
                  moduleOutput: MainCameraModuleOutput? = nil) {
        guard let viewController = self.createModule(moduleOutput: moduleOutput),
              let parent = parent else { return }
        
        self.presentedViewController = viewController
        parent.pushViewController(viewController, animated: true)
    }
    
    func presentIn(_ parent: UIViewController?,
                   animated: Bool,
                   moduleOutput: MainCameraModuleOutput? = nil) {
        guard let viewController = self.createModule(moduleOutput: moduleOutput),
              let parent = parent else { return }
        
        let navigationController = UINavigationController(rootViewController: viewController)
        self.presentedViewController = viewController
        
        navigationController.modalPresentationStyle = .fullScreen
        parent.present(navigationController, animated: animated, completion: nil)
    }
    
    func createModule(moduleOutput: MainCameraModuleOutput?) -> MainCameraViewController? {
        let view: MainCameraViewController = .init()
        let presenter = MainCameraPresenter()
        let router = MainCameraRouter()
        let camera = CameraConfigurationImplementation()
        let storage = CameraSettingsStorageImplementation.default
        let stepByStepApplier = CameraStepByStepPostApplierImplementation()
        let croppingService = CroppingServiceImplementation()
        let frameApplyingService = FrameApplyingServiceImplementation()
        let filmGrainApplyingService = FilmGrainApplyingServiceImplementation()
        let colorCorrectionApplyingService = ColorCorrectionApplyingServiceImplementation()
        let liveApplier = CameraLiveApplierImplementation()
        let whiteBalanceService = WhiteBalanceCalculatingServiceImplementation()
        let builder = MainCameraModulesBuilderImplementation()
        let arrangeService = ControlArrangeServiceImplementation.default
        let soundService = ShutterSoundServiceImplementation()
        let captureEventService = CaptureEventListeningServiceImplementation()
        let lastPhotoService = LastPhotoServiceImplementation()
        let feedbackService = FeedbackServiceImplementation()
        
        liveApplier.view = view
        liveApplier.camera = camera

        var photoApplier: CameraStepByStepPostApplier = stepByStepApplier

        if FeatureFlags.isNewPipelineEnabled {
            let pipelineService = CameraPipelineServiceImplementation()
            let photoRenderingService = PhotoRenderingServiceImplementation()
            let previewService = PipelinePreviewService()
            let pipelinePhotoApplier = PipelinePhotoApplier()

            pipelineService.croppingService = croppingService
            pipelineService.colorCorrectionApplyingService = colorCorrectionApplyingService
            pipelineService.frameApplyingService = frameApplyingService

            photoRenderingService.pipelineService = pipelineService

            previewService.view = view
            previewService.camera = camera
            previewService.settingsStorage = storage
            previewService.pipelineService = pipelineService

            pipelinePhotoApplier.settingsStorage = storage
            pipelinePhotoApplier.photoRenderingService = photoRenderingService
            pipelinePhotoApplier.presetMapper = PresetMapperImplementation()
            pipelinePhotoApplier.analyticsService = AnalyticsServiceImplementation.default
            pipelinePhotoApplier.controlPhotosStorage = ControlPhotosStorageImplementation.default
            pipelinePhotoApplier.presetsStorage = PresetsStorageImplementation.default

            liveApplier.previewEffectsService = previewService
            camera.previewFrameDelegate = previewService
            photoApplier = pipelinePhotoApplier
        } else {
            let previewEffectsService = LivePreviewEffectsServiceImplementation()

            previewEffectsService.view = view
            previewEffectsService.camera = camera
            previewEffectsService.settingsStorage = storage
            previewEffectsService.colorCorrectionApplyingService = colorCorrectionApplyingService
            previewEffectsService.filmGrainApplyingService = filmGrainApplyingService
            previewEffectsService.frameApplyingService = frameApplyingService
            previewEffectsService.croppingService = croppingService

            liveApplier.previewEffectsService = previewEffectsService
            camera.previewFrameDelegate = previewEffectsService
        }
        
        stepByStepApplier.settingsStorage = storage
        stepByStepApplier.croppingService = croppingService
        stepByStepApplier.frameApplyingService = frameApplyingService
        stepByStepApplier.filmGrainApplyingService = filmGrainApplyingService
        stepByStepApplier.colorCorrectionApplyingService = colorCorrectionApplyingService
        stepByStepApplier.controlPhotosStorage = ControlPhotosStorageImplementation.default
        stepByStepApplier.presetsStorage = PresetsStorageImplementation.default
        
        camera.settingsStorage = storage
        camera.analyticsService = AnalyticsServiceImplementation.default
        camera.stepByStepApplier = photoApplier        
        
        presenter.view = view
        presenter.router = router
        presenter.camera = camera
        presenter.settingsStorage = storage
        presenter.liveApplier = liveApplier
        presenter.moduleBuilder = builder
        presenter.arrangeService = arrangeService
        presenter.soundService = soundService
        presenter.presetsStorage = PresetsStorageImplementation.default
        presenter.presetMapper = PresetMapperImplementation()
        presenter.proSubscriptionService = ProSubscriptionServiceImplementation.default
        presenter.onboardingService = OnboardingServiceImplementation()
        presenter.captureEventService = captureEventService
        presenter.analyticsService = AnalyticsServiceImplementation.default

        presenter.feedbackService = feedbackService
        feedbackService.controlPhotosStorage = ControlPhotosStorageImplementation.default

        presenter.lastPhotoService = lastPhotoService
        lastPhotoService.output = presenter

        captureEventService.output = presenter
        captureEventService.viewController = view
        
        builder.router = router
        builder.parent = presenter
        
        view.output = presenter
        
        router.output = presenter
        
        router.view = view
        presenter.moduleOutput = moduleOutput
        
        camera.output = presenter
        camera.view = view
        camera.whiteBalanceService = whiteBalanceService
                
        return view
    }
    
}
