//
//  CameraStepByStepPostApplier.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 19.02.2024.
//

import Foundation
import AVFoundation
import UIKit
import Photos
import CoreImage
import ImageIO

protocol CameraStepByStepPostApplier {
    func finishProcessingPhoto(for output: AVCapturePhotoOutput,
                               didFinishProcessingPhoto photo: AVCapturePhoto)
    
    func finishCapture(for output: AVCapturePhotoOutput,
                       didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings)
}

class CameraStepByStepPostApplierImplementation: CameraStepByStepPostApplier {
    
    // MARK: - Injected
    
    var settingsStorage: CameraSettingsStorage!
    var croppingService: CroppingService!
    var frameApplyingService: FrameApplyingService!
    var filmGrainApplyingService: FilmGrainApplyingService!
    var colorCorrectionApplyingService: ColorCorrectionApplyingService!
    var controlPhotosStorage: ControlPhotosStorage!
    var presetsStorage: PresetsStorage!
    
    // MARK: - Private
    
    private let queue = DispatchQueue(label: "photo-processing", qos: .userInitiated)
    private var rawPhotoTempURL: URL?
    private var compressedPhoto: AVCapturePhoto?
    private let ciContext = CIContext()
    
    func finishProcessingPhoto(for output: AVCapturePhotoOutput,
                               didFinishProcessingPhoto photo: AVCapturePhoto) {
        if photo.isRawPhoto {
            preSave(rawPhoto: photo)
        } else {
            preSave(photo: photo)
        }
    }
    
    func finishCapture(for output: AVCapturePhotoOutput,
                       didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        // Rendered edits go into the compressed photo only,
        // so a RAW capture is always saved untouched through the plain path
        let isFrameActive = settingsStorage.frameControl?.isActive ?? false
        let isNoiseActive = settingsStorage.noiseControl?.isActive ?? false
        let isColorCorrectionActive = !currentColorCorrection.isNeutral
        let isBlackWhiteActive = settingsStorage.blackWhiteControl?.isActive ?? false
        let hasRenderedEdits = (isFrameActive || isNoiseActive || isColorCorrectionActive || isBlackWhiteActive) && rawPhotoTempURL == nil

        switch settingsStorage.formControl.aspectRatio {
        case .threeByFour:
            hasRenderedEdits ? saveCroppedPhoto() : savePhoto()
        case .oneByOne, .nineBySixteen, .tenBySixteen:
            saveCroppedPhoto()
        }
    }
    
}

private extension CameraStepByStepPostApplierImplementation {
    
    private func makeUniqueDNGFileURL() -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = ProcessInfo.processInfo.globallyUniqueString
        return tempDir.appendingPathComponent(fileName).appendingPathExtension("dng")
    }
    
    func getImage(_ photo: AVCapturePhoto) -> UIImage {
        // Get the image from the photo buffer
        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            fatalError("Cannot create image from data")
        }
        
        return image
    }
    
    func applyForm(for image: inout UIImage) {
        let selectedAspectRatio = settingsStorage.formControl.aspectRatio
        let cropRect = croppingService.crop(size: image.size, for: selectedAspectRatio.aspectRatio)
        if let croppedImage = image.cropping(to: cropRect) {
            image = croppedImage
        }
    }
    
    func preSave(photo: AVCapturePhoto) {
        compressedPhoto = photo
    }
    
    func preSave(rawPhoto: AVCapturePhoto) {
        guard let data = rawPhoto.fileDataRepresentation() else {
            return
        }
        
        do {
            let url = self.makeUniqueDNGFileURL()
            try data.write(to: url)
            
            rawPhotoTempURL = url
        } catch {
            fatalError("Couldn't write DNG file to the URL.")
        }
    }
    
    func savePhoto() {
        guard let compressedData = compressedPhoto?.fileDataRepresentation() else {
            return
        }
        
        let presetName = presetsStorage.appliedPresetName(in: settingsStorage)
        var createdAssetId: String?

        PHPhotoLibrary.shared().performChanges({
            let creationRequest = PHAssetCreationRequest.forAsset()
            createdAssetId = creationRequest.placeholderForCreatedAsset?.localIdentifier
            
            if let url = self.rawPhotoTempURL {
                creationRequest.addResource(with: .photo,
                                            data: compressedData,
                                            options: nil)
                
                let options = PHAssetResourceCreationOptions()
                options.shouldMoveFile = true
                creationRequest.addResource(with: .alternatePhoto,
                                            fileURL: url,
                                            options: options)
            } else {
                creationRequest.addResource(with: .photo,
                                            data: compressedData,
                                            options: nil)
            }
        }, completionHandler: { success, error in
            if let error = error {
                print(error.localizedDescription)
            }
            
            if success, let id = createdAssetId {
                self.rememberPhoto(withId: id, presetName: presetName)
            }
            
            self.compressedPhoto = nil
            self.rawPhotoTempURL = nil
        })
    }
    
    func rememberPhoto(withId id: String, presetName: String?) {
        DispatchQueue.main.async {
            self.controlPhotosStorage.add(id, presetName: presetName)
        }
    }
    
    func saveCroppedPhoto() {
        guard let originalData = compressedPhoto?.fileDataRepresentation() else { return }
        
        let presetName = presetsStorage.appliedPresetName(in: settingsStorage)
        var createdAssetId: String?
        
        PHPhotoLibrary.shared().performChanges({
            let req = PHAssetCreationRequest.forAsset()
            req.addResource(with: .photo, data: originalData, options: nil)  // ✅ original
            createdAssetId = req.placeholderForCreatedAsset?.localIdentifier
        }, completionHandler: { success, error in
            guard success, error == nil, let id = createdAssetId else { return }
            
            self.rememberPhoto(withId: id, presetName: presetName)
            
            // Apply crop as an edit so user can "Revert to Original"
            self.applyCropEdit(assetLocalId: id,
                               aspect: self.settingsStorage.formControl.aspectRatio,
                               ciContext: self.ciContext)
        })
    }
    
    func applyCropEdit(assetLocalId: String,
                       aspect: FormCameraControl.PhotoAspectRatio,
                       ciContext: CIContext) {
        
        let asset = PHAsset.fetchAssets(withLocalIdentifiers: [assetLocalId], options: nil).firstObject
        guard let asset else { return }
        
        let inputOptions = PHContentEditingInputRequestOptions()
        inputOptions.canHandleAdjustmentData = { adj in
            adj.formatIdentifier == "tomark.controlcamera.crop" && adj.formatVersion == "1"
        }
        
        asset.requestContentEditingInput(with: inputOptions) { input, _ in
            guard let input, let originalURL = input.fullSizeImageURL else { return }

            do {
                let originalData = try Data(contentsOf: originalURL)

                // 3:4 matches the sensor output, so no crop is needed —
                // the edit then consists of the frame only
                let targetAspect: CGFloat? = aspect == .threeByFour ? nil : aspect.aspectRatio

                let renderedData = try self.cropToAspectPreservingMetadata(
                    originalData: originalData,
                    targetAspect: targetAspect,
                    ciContext: ciContext
                )

                let output = PHContentEditingOutput(contentEditingInput: input)

                // Write the edited (cropped) image
                try renderedData.write(to: output.renderedContentURL, options: .atomic)

                // Save adjustment data so Photos (and your app) knows an edit exists
                let frameControl = self.settingsStorage.frameControl
                let noiseControl = self.settingsStorage.noiseControl
                let isFrameActive = frameControl?.isActive == true
                let isNoiseActive = noiseControl?.isActive == true
                let colorCorrection = self.currentColorCorrection
                let payload = try JSONEncoder().encode(CropAdjustment(aspectRawValue: aspect.rawValue,
                                                                      frameWidth: isFrameActive ? frameControl?.selectedWidth : nil,
                                                                      frameColor: isFrameActive ? self.settingsStorage.borderColorControl?.selectedColor.rawValue : nil,
                                                                      noiseLevel: isNoiseActive ? noiseControl?.selectedLevel : nil,
                                                                      colorCorrection: colorCorrection.isNeutral ? nil : ColorCorrectionAdjustment(correction: colorCorrection),
                                                                      blackAndWhite: self.settingsStorage.blackWhiteControl?.isActive == true ? true : nil))
                output.adjustmentData = PHAdjustmentData(
                    formatIdentifier: "tomark.controlcamera.crop",
                    formatVersion: "1",
                    data: payload
                )
                
                PHPhotoLibrary.shared().performChanges({
                    let change = PHAssetChangeRequest(for: asset)
                    change.contentEditingOutput = output
                }, completionHandler: nil)
                
            } catch {
                print("applyCropEdit error:", error)
            }
        }
    }
    
    func cropToAspectPreservingMetadata(originalData: Data,
                                        targetAspect: CGFloat?,
                                        ciContext: CIContext) throws -> Data {
        
        // 1) Read metadata from original encoded image
        guard let source = CGImageSourceCreateWithData(originalData as CFData, nil) else {
            throw PhotoCropError.cannotCreateSource
        }
        guard var props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            throw PhotoCropError.cannotReadMetadata
        }
        
        let exifOrientation = (props[kCGImagePropertyOrientation] as? UInt32) ?? 1
        let outputUTI = CGImageSourceGetType(source)
        
        // 2) Create CIImage and apply EXIF orientation so “what you see” is what you crop
        guard let ciImage = CIImage(data: originalData) else {
            throw PhotoCropError.cannotCreateCIImage
        }
        let oriented = ciImage.oriented(forExifOrientation: Int32(exifOrientation))
        
        // 3) Compute a centered crop rect to match target aspect ratio
        let extent = oriented.extent
        let currentAspect = extent.width / extent.height

        var cropRect = extent

        if let targetAspect = targetAspect {
            if currentAspect > targetAspect {
                // Image is too wide -> crop width
                let newWidth = extent.height * targetAspect
                let x = extent.midX - newWidth / 2
                cropRect = CGRect(x: x, y: extent.minY, width: newWidth, height: extent.height)
            } else {
                // Image is too tall -> crop height
                let newHeight = extent.width / targetAspect
                let y = extent.midY - newHeight / 2
                cropRect = CGRect(x: extent.minX, y: y, width: extent.width, height: newHeight)
            }

            cropRect = cropRect.integral.intersection(extent)
        }

        let cropped = oriented.cropped(to: cropRect)

        // 3.1) Apply the curve color correction first, so the grain and the
        // frame are laid over the already corrected image
        var processed = cropped
        let colorCorrection = currentColorCorrection
        if !colorCorrection.isNeutral {
            processed = colorCorrectionApplyingService.applyCorrection(colorCorrection, to: processed)
        }

        // 3.2) Convert to black and white after the curves: the channel
        // controls keep working as classic monochrome color filters,
        // so the B&W look stays tunable
        if settingsStorage.blackWhiteControl?.isActive == true {
            processed = colorCorrectionApplyingService.applyMonochrome(to: processed)
        }

        // 3.3) Overlay film grain if the control is active. Applied before
        // the frame so the border itself stays clean
        if let noiseControl = settingsStorage.noiseControl, noiseControl.isActive {
            processed = filmGrainApplyingService.applyGrain(to: processed,
                                                            intensity: noiseControl.grainIntensity,
                                                            grainSize: noiseControl.grainSize)
        }

        // 3.4) Add the frame border around the image if the control is active
        if let frameControl = settingsStorage.frameControl, frameControl.isActive {
            let borderColor = settingsStorage.borderColorControl?.selectedColor ?? .white
            processed = frameApplyingService.applyFrame(to: processed,
                                                        relativeWidth: frameControl.selectedWidth,
                                                        color: borderColor.cgColor)
        }

        // 4) Render processed pixels
        guard let renderedImage = ciContext.createCGImage(processed, from: processed.extent) else {
            throw PhotoCropError.cannotCreateCGImage
        }

        // CIContext renders with a premultiplied alpha channel even though the
        // photo is fully opaque, which bloats the file and doubles the memory
        // needed for decoding (writeImageAtIndex warning), so strip the alpha
        let cgImage = makeOpaqueCGImage(renderedImage)

        // 5) Update metadata: new dimensions + orientation baked into pixels
        let newW = Int(processed.extent.width)
        let newH = Int(processed.extent.height)
        
        props[kCGImagePropertyPixelWidth] = newW
        props[kCGImagePropertyPixelHeight] = newH
        props[kCGImagePropertyOrientation] = 1
        
        if var exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            exif[kCGImagePropertyExifPixelXDimension] = newW
            exif[kCGImagePropertyExifPixelYDimension] = newH
            props[kCGImagePropertyExifDictionary] = exif
        }
        
        // 6) Re-encode with metadata
        let outData = NSMutableData()
        guard let outputUTI, let dest = CGImageDestinationCreateWithData(outData, outputUTI, 1, nil) else {
            throw PhotoCropError.cannotCreateDestination
        }
        
        CGImageDestinationAddImage(dest, cgImage, props as CFDictionary)
        
        guard CGImageDestinationFinalize(dest) else {
            throw PhotoCropError.cannotFinalize
        }
        
        return outData as Data
    }
    
    var currentColorCorrection: CurveColorCorrection {
        return CurveColorCorrection(contrast: settingsStorage.contrastControl?.normalizedLevel ?? 0,
                                    red: settingsStorage.redControl?.normalizedLevel ?? 0,
                                    green: settingsStorage.greenControl?.normalizedLevel ?? 0,
                                    blue: settingsStorage.blueControl?.normalizedLevel ?? 0)
    }

    func makeOpaqueCGImage(_ image: CGImage) -> CGImage {
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)

        guard let context = CGContext(data: nil,
                                      width: image.width,
                                      height: image.height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: 0,
                                      space: colorSpace,
                                      bitmapInfo: bitmapInfo.rawValue) else {
            return image
        }

        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))

        return context.makeImage() ?? image
    }

    private struct ColorCorrectionAdjustment: Codable {
        let contrast: CGFloat
        let red: CGFloat
        let green: CGFloat
        let blue: CGFloat

        init(correction: CurveColorCorrection) {
            contrast = correction.contrast
            red = correction.red
            green = correction.green
            blue = correction.blue
        }
    }

    private struct CropAdjustment: Codable {
        let aspectRawValue: String
        let frameWidth: CGFloat?
        let frameColor: String?
        let noiseLevel: CGFloat?
        let colorCorrection: ColorCorrectionAdjustment?
        let blackAndWhite: Bool?
    }
    
    enum PhotoCropError: Error {
        case cannotCreateSource
        case cannotReadMetadata
        case cannotCreateCIImage
        case cannotCreateCGImage
        case cannotCreateDestination
        case cannotFinalize
    }
    
}
