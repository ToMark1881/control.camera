//
//  CameraLiveApplier.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 22.02.2024.
//

import UIKit

protocol CameraLiveApplier {
    func applyControlIfNeeded(_ control: CameraControl)
    /// Shows the effects of the storage in the live preview only.
    /// nil returns the preview to the applied settings
    func previewEffects(of storage: CameraSettingsStorage?)
}

class CameraLiveApplierImplementation: CameraLiveApplier {
    
    weak var view: CameraViewConfiguration!
    weak var camera: CameraConfiguration!
    var previewEffectsService: LivePreviewEffectsService!

    func applyControlIfNeeded(_ control: CameraControl) {
        switch control {
        case is FormCameraControl:
            applyFormControl(control as? FormCameraControl)
        case is VideoDeviceCameraControl:
            applyDeviceControl(control as? VideoDeviceCameraControl)
        case is ZoomCameraControl:
            applyZoomControl(control as? ZoomCameraControl)
        case is ShowUICameraControl:
            applyUIControl(control as? ShowUICameraControl)
        case is FocusCameraControl:
            applyFocusControl(control as? FocusCameraControl)
        case is ExposureCameraControl:
            applyExposureControl(control as? ExposureCameraControl)
        case is ISOCameraControl:
            applyISOControl(control as? ISOCameraControl)
        case is WhiteBalanceCameraControl:
            applyWhiteBalanceControl(control as? WhiteBalanceCameraControl)
        case is WhiteBalancePresetCameraControl:
            applyWhiteBalancePresetControl(control as? WhiteBalancePresetCameraControl)
        case is FormatCameraControl:
            applyFormatControl(control as? FormatCameraControl)
        case is NoiseCameraControl,
             is ColorCorrectionCameraControl,
             is BlackWhiteCameraControl,
             is FrameCameraControl,
             is BorderColorCameraControl,
             is RecipeCameraControl:
            previewEffectsService.refresh()
        default:
            break
        }
    }

    func previewEffects(of storage: CameraSettingsStorage?) {
        if let storage = storage {
            previewEffectsService.preview(storage)
        } else {
            previewEffectsService.refresh()
        }
    }
    
}

private extension CameraLiveApplierImplementation {
    
    func applyFormControl(_ control: FormCameraControl?) {
        guard let control = control else {
            return
        }
        
        let updatedAspectRatio = control.aspectRatio.aspectRatio
        let updatedFormConstraint = view.cameraContainerAspectRatioConstraint.constraintWithMultiplier(updatedAspectRatio)
        view.cameraContainerView.removeConstraint(view.cameraContainerAspectRatioConstraint)
        view.cameraContainerView.addConstraint(updatedFormConstraint)
        view.cameraContainerAspectRatioConstraint = updatedFormConstraint
        
        UIView.animate(withDuration: 0.3) {
            self.view.view.layoutIfNeeded()
        }

        // The bordered preview crops to the selected aspect itself,
        // so its state snapshot must follow the form changes
        previewEffectsService.refresh()
    }
    
    func applyDeviceControl(_ control: VideoDeviceCameraControl?) {
        guard let selectedDevice = control?.selectedDevice else {
            return
        }
        
        camera.changeDevice(selectedDevice.type)
    }
    
    func applyZoomControl(_ control: ZoomCameraControl?) {
        guard let selectedValue = control?.controlValue.selected else {
            return
        }
        
        camera.setZoomFactor(selectedValue)
    }
    
    func applyUIControl(_ control: ShowUICameraControl?) {
        guard let isActive = control?.controlValue.isActive else {
            return
        }
        
        view.showControlContainer(isActive)
    }
    
    func applyFocusControl(_ control: FocusCameraControl?) {
        guard let control = control else {
            return
        }
        
        switch control.focusType {
        case .auto:
            camera.setAutoFocus()
            
        case .locked(let lensPosition):
            camera.setLockedFocus(with: lensPosition)
        }
    }
    
    func applyExposureControl(_ control: ExposureCameraControl?) {
        guard let control = control else {
            return
        }
        
        switch control.exposureType {
        case .auto:
            camera.setAutoExposure()
        case .locked(let duration):
            camera.setCustomExposure(duration)
        }
    }
    
    func applyISOControl(_ control: ISOCameraControl?) {
        guard let control = control else {
            return
        }
        
        switch control.isoType {
        case .auto:
            camera.setAutoISO()
        case .locked(let iso):
            camera.setCustomISO(iso)
        }
    }
    
    func applyWhiteBalanceControl(_ control: WhiteBalanceCameraControl?) {
        guard let control = control else {
            return
        }
        
        switch control.whiteBalanceType {
        case .auto:
            camera.setAutoWhiteBalance()
        case .locked(let kelvinTemp):
            camera.setCustomWhiteBalance(kelvinTemp, tint: nil)
        }
    }
    
    func applyWhiteBalancePresetControl(_ control: WhiteBalancePresetCameraControl?) {
        guard let control = control, !control.isCustom else {
            return
        }
        
        if let preset = control.preset {
            camera.setCustomWhiteBalance(preset.temperature, tint: preset.tint)
        } else {
            camera.setAutoWhiteBalance()
        }
    }
    
    func applyFormatControl(_ control: FormatCameraControl?) {
        guard let control = control else {
            return
        }

        camera.updatePhotoFormat()

        // RAW disables the live effects preview, so the pipeline state
        // must follow the format changes
        previewEffectsService.refresh()
    }
    
}
