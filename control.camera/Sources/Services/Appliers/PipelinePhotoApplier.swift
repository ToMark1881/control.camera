//
//  PipelinePhotoApplier.swift
//  control.camera
//

import Foundation
import AVFoundation
import Photos
import CoreImage
import ImageIO
import UniformTypeIdentifiers

/// Saving path of the new pipeline (FeatureFlags.isNewPipelineEnabled).
/// The captured file is stored as the original of the asset, and the look
/// is added as a Photos edit rendered by the same graph as the preview.
/// The edit carries the recipe, so the user can revert to the original
/// and a RAW photo can be developed again with the same dials
class PipelinePhotoApplier: CameraStepByStepPostApplier {

    /// What one shutter press produced
    struct Capture {
        /// HEIC or JPEG
        var processedData: Data?
        /// DNG
        var rawData: Data?
    }

    enum RenderError: Error {
        case nothingCaptured
        case cannotReadSource
        case cannotDevelopRAW
        case cannotRender
        case cannotEncode
    }

    // MARK: - Injected

    var settingsStorage: CameraSettingsStorage!
    var pipelineService: CameraPipelineService!
    /// nil in the tests
    var analyticsService: AnalyticsService?
    /// nil in the tests
    var controlPhotosStorage: ControlPhotosStorage?
    /// nil in the tests
    var presetsStorage: PresetsStorage?

    // MARK: - Private

    private enum Constants {
        static let adjustmentFormatIdentifier = "tomark.controlcamera.recipe"
        static let adjustmentFormatVersion = "1"
        static let renderedRAWQuality: CGFloat = 0.92
    }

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
        let adjustment = Adjustment(settings: settings, storage: settingsStorage)
        let presetName = presetsStorage?.appliedPresetName(in: settingsStorage)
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

            self?.applyEdit(to: assetIdentifier, capture: capture, settings: settings, adjustment: adjustment)
        })
    }

    /// The edited file: the pipeline output with the metadata of the source.
    /// HEIC and JPEG keep their format, RAW is developed into JPEG
    func renderEdit(of capture: Capture, settings: PipelineSettings) throws -> Data {
        guard let sourceData = capture.rawData ?? capture.processedData else {
            throw RenderError.nothingCaptured
        }

        guard let imageSource = CGImageSourceCreateWithData(sourceData as CFData, nil),
              var properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any] else {
            throw RenderError.cannotReadSource
        }

        let source: PipelineSource
        var outputType = CGImageSourceGetType(imageSource)

        if let rawData = capture.rawData {
            source = .sceneLinear(try developRAW(rawData))
            // The rendered content of an edit must be a regular photo file
            outputType = UTType.jpeg.identifier as CFString
            properties[kCGImageDestinationLossyCompressionQuality] = Constants.renderedRAWQuality
        } else {
            // Raw codes with the EXIF orientation baked in. The session
            // keeps the camera in sRGB while the pipeline is on
            guard let codes = CIImage(data: sourceData, options: [.colorSpace: NSNull(),
                                                                  .applyOrientationProperty: true]) else {
                throw RenderError.cannotReadSource
            }

            source = .displayReferred(codes, transfer: .sRGB)
        }

        let image = pipelineService.makeImage(from: source, settings: settings)

        guard let cgImage = pipelineService.makeCGImage(from: image) else {
            throw RenderError.cannotRender
        }

        // The pixels are upright and may have a new size after the crop
        // and the frame; everything else stays as the camera wrote it
        properties[kCGImagePropertyPixelWidth] = cgImage.width
        properties[kCGImagePropertyPixelHeight] = cgImage.height
        properties[kCGImagePropertyOrientation] = CGImagePropertyOrientation.up.rawValue

        if var tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            tiff[kCGImagePropertyTIFFOrientation] = CGImagePropertyOrientation.up.rawValue
            properties[kCGImagePropertyTIFFDictionary] = tiff
        }

        if var exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            exif[kCGImagePropertyExifPixelXDimension] = cgImage.width
            exif[kCGImagePropertyExifPixelYDimension] = cgImage.height
            properties[kCGImagePropertyExifDictionary] = exif
        }

        let output = NSMutableData()

        guard let outputType = outputType,
              let destination = CGImageDestinationCreateWithData(output, outputType, 1, nil) else {
            throw RenderError.cannotEncode
        }

        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw RenderError.cannotEncode
        }

        return output as Data
    }

}

private extension PipelinePhotoApplier {

    /// Everything needed to repeat the edit, stored in PHAdjustmentData
    struct Adjustment: Codable {
        let recipe: Recipe
        let aspect: String
        let frameWidth: CGFloat
        let frameColor: String
        let red: CGFloat
        let green: CGFloat
        let blue: CGFloat
        let blackAndWhite: Bool

        init(settings: PipelineSettings, storage: CameraSettingsStorage) {
            recipe = settings.recipe
            aspect = (storage.formControl?.aspectRatio ?? .threeByFour).rawValue
            frameWidth = settings.frameRelativeWidth
            frameColor = (storage.borderColorControl?.selectedColor ?? .white).rawValue
            red = settings.channels.red
            green = settings.channels.green
            blue = settings.channels.blue
            blackAndWhite = settings.isBlackWhiteActive
        }
    }

    /// Scene-linear image in the working space of the pipeline context
    func developRAW(_ data: Data) throws -> CIImage {
        guard let filter = CIRAWFilter(imageData: data, identifierHint: nil) else {
            throw RenderError.cannotDevelopRAW
        }

        // No tone curve and no gamut compression: the pipeline expects
        // scene light and shapes it itself. Assumptions, to be tuned on
        // a device against the look of the preview
        filter.boostAmount = 0
        filter.isGamutMappingEnabled = false

        if filter.isLocalToneMapSupported {
            filter.localToneMapAmount = 0
        }

        guard let image = filter.outputImage else {
            throw RenderError.cannotDevelopRAW
        }

        return image
    }

    func applyEdit(to assetIdentifier: String,
                   capture: Capture,
                   settings: PipelineSettings,
                   adjustment: Adjustment) {
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil).firstObject else {
            Logger.shared.log("PipelinePhotoApplier: cannot find the saved photo")
            analyticsService?.track(error: .editFailed)
            return
        }

        let options = PHContentEditingInputRequestOptions()
        options.canHandleAdjustmentData = { adjustmentData in
            return adjustmentData.formatIdentifier == Constants.adjustmentFormatIdentifier
                && adjustmentData.formatVersion == Constants.adjustmentFormatVersion
        }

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

                    try self.renderEdit(of: capture, settings: settings)
                        .write(to: output.renderedContentURL, options: .atomic)

                    output.adjustmentData = PHAdjustmentData(formatIdentifier: Constants.adjustmentFormatIdentifier,
                                                             formatVersion: Constants.adjustmentFormatVersion,
                                                             data: try JSONEncoder().encode(adjustment))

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
