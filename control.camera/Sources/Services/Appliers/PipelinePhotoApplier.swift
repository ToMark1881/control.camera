//
//  PipelinePhotoApplier.swift
//  control.camera
//

import Foundation
import AVFoundation
import Photos

/// Saving path of the new pipeline (FeatureFlags.isNewPipelineEnabled).
/// The captured file is stored as the original of the asset, and the look
/// is added as a Photos edit rendered by the same graph as the preview.
/// The edit carries the control values, so the user can revert to the original
/// and a RAW photo can be developed again with the same dials
class PipelinePhotoApplier: CameraStepByStepPostApplier {

    /// What one shutter press produced
    struct Capture {
        /// HEIC or JPEG
        var processedData: Data?
        /// DNG
        var rawData: Data?
    }

    // MARK: - Injected

    var settingsStorage: CameraSettingsStorage!
    var photoRenderingService: PhotoRenderingService!
    var presetMapper: PresetMapper!
    /// nil in the tests
    var analyticsService: AnalyticsService?
    /// nil in the tests
    var controlPhotosStorage: ControlPhotosStorage?
    /// nil in the tests
    var presetsStorage: PresetsStorage?

    // MARK: - Private

    private let queue = DispatchQueue(label: "pipeline-photo-processing", qos: .userInitiated)
    private var pendingCapture = Capture()

    func finishProcessingPhoto(for output: AVCapturePhotoOutput,
                               didFinishProcessingPhoto photo: AVCapturePhoto) {
        guard let data = photo.fileDataRepresentation() else {
            Logger.shared.log("PipelinePhotoApplier: the photo has no file data")
            analyticsService?.track(error: .processingFailed)
            return
        }

        if photo.isRawPhoto {
            pendingCapture.rawData = data
        } else {
            pendingCapture.processedData = data
        }
    }

    func finishCapture(for output: AVCapturePhotoOutput,
                       didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        let capture = pendingCapture
        pendingCapture = Capture()

        // RAW is the original when there is one, its companion is not needed
        guard let originalData = capture.rawData ?? capture.processedData else {
            return
        }

        // The dials as they were at the moment of the shot
        let settings = PipelineSettings(storage: settingsStorage)
        let presetName = presetsStorage?.appliedPresetName(in: settingsStorage)
        let adjustment = PhotoAdjustment(values: presetMapper.snapshot(from: settingsStorage),
                                         presetId: presetName == nil ? nil : presetsStorage?.selectedPresetId)
        var assetIdentifier: String?

        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: .photo, data: originalData, options: nil)
            assetIdentifier = request.placeholderForCreatedAsset?.localIdentifier
        }, completionHandler: { [weak self] success, error in
            guard success, let assetIdentifier = assetIdentifier else {
                Logger.shared.log(error, descriptions: "PipelinePhotoApplier: cannot save the photo")
                self?.analyticsService?.track(error: .saveFailed)
                return
            }

            DispatchQueue.main.async {
                self?.controlPhotosStorage?.add(assetIdentifier, presetName: presetName)
            }

            // A photo that the dials leave untouched stays a plain original.
            // RAW always gets a developed version to look at
            guard capture.rawData != nil || !settings.isNeutral else {
                return
            }

            self?.applyEdit(to: assetIdentifier, originalData: originalData, settings: settings, adjustment: adjustment)
        })
    }

}

private extension PipelinePhotoApplier {

    func applyEdit(to assetIdentifier: String,
                   originalData: Data,
                   settings: PipelineSettings,
                   adjustment: PhotoAdjustment) {
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil).firstObject else {
            Logger.shared.log("PipelinePhotoApplier: cannot find the saved photo")
            analyticsService?.track(error: .editFailed)
            return
        }

        let options = PHContentEditingInputRequestOptions()
        options.canHandleAdjustmentData = PhotoAdjustment.canRead

        asset.requestContentEditingInput(with: options) { [weak self] input, _ in
            guard let input = input else {
                Logger.shared.log("PipelinePhotoApplier: no editing input for the saved photo")
                self?.analyticsService?.track(error: .editFailed)
                return
            }

            // Rendering a full size photo must not block the main thread
            self?.queue.async {
                guard let self = self else { return }

                do {
                    let output = PHContentEditingOutput(contentEditingInput: input)

                    try self.photoRenderingService.makeFile(from: PhotoSource(data: originalData),
                                                            development: PhotoDevelopment(),
                                                            settings: settings,
                                                            type: nil)
                        .write(to: output.renderedContentURL, options: .atomic)

                    output.adjustmentData = try adjustment.makeAdjustmentData(isShotWithControl: true)

                    PHPhotoLibrary.shared().performChanges({
                        PHAssetChangeRequest(for: asset).contentEditingOutput = output
                    }, completionHandler: { success, error in
                        if !success {
                            Logger.shared.log(error, descriptions: "PipelinePhotoApplier: cannot save the edit")
                            self.analyticsService?.track(error: .editFailed)
                        }
                    })
                } catch {
                    Logger.shared.log(error, descriptions: "PipelinePhotoApplier: cannot render the edit")
                    self.analyticsService?.track(error: .editFailed)
                }
            }
        }
    }

}
