//
//  PhotoRenderingService.swift
//  control.camera
//

import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The look of a photo file, for the camera and for the editor
protocol PhotoRenderingService {
    /// sRGB codes, the same for the screen and for the file
    func makeImage(from source: PhotoSource,
                   development: PhotoDevelopment,
                   settings: PipelineSettings) throws -> CIImage

    /// The edited file with the metadata of the source.
    /// - Parameter type: nil keeps HEIC and JPEG, anything else becomes JPEG
    func makeFile(from source: PhotoSource,
                  development: PhotoDevelopment,
                  settings: PipelineSettings,
                  type: UTType?) throws -> Data
}

class PhotoRenderingServiceImplementation: PhotoRenderingService {

    enum RenderError: Error {
        case cannotRender
        case cannotEncode
    }

    // MARK: - Injected

    var pipelineService: CameraPipelineService!

    // MARK: - Private

    private enum Constants {
        static let convertedPhotoQuality: CGFloat = 0.92
        /// EXIF ColorSpace
        static let exifSRGB = 1
    }

    func makeImage(from source: PhotoSource,
                   development: PhotoDevelopment,
                   settings: PipelineSettings) throws -> CIImage {
        var settings = settings

        if !source.isRAW {
            settings.recipe.exposure += development.exposure
        }

        // The dials are set by the preview, and its frames already have
        // the tone of the camera. RAW gets the same tone first, so
        // the film lands on it the way the user saw it
        let codes = PipelineKernels.srgbCodes(try source.image(for: development))

        return pipelineService.makeImage(from: .displayReferred(codes, transfer: .sRGB), settings: settings)
    }

    func makeFile(from source: PhotoSource,
                  development: PhotoDevelopment,
                  settings: PipelineSettings,
                  type: UTType?) throws -> Data {
        let image = try makeImage(from: source, development: development, settings: settings)

        guard let cgImage = pipelineService.makeCGImage(from: image) else {
            throw RenderError.cannotRender
        }

        // The rendered content of an edit must be a regular photo file
        let outputType = type ?? ([.heic, .jpeg].contains(source.type) ? source.type : .jpeg)
        let output = NSMutableData()

        guard let destination = CGImageDestinationCreateWithData(output,
                                                                 outputType.identifier as CFString,
                                                                 1,
                                                                 nil) else {
            throw RenderError.cannotEncode
        }

        var properties = makeProperties(from: source.properties, for: cgImage)

        if outputType != source.type {
            properties[kCGImageDestinationLossyCompressionQuality] = Constants.convertedPhotoQuality
        }

        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw RenderError.cannotEncode
        }

        return output as Data
    }

}

private extension PhotoRenderingServiceImplementation {

    /// The pixels are upright, in sRGB, and may have a new size after the
    /// crop and the frame; everything else stays as the camera wrote it
    func makeProperties(from source: [CFString: Any], for image: CGImage) -> [CFString: Any] {
        var properties = source
        properties[kCGImagePropertyPixelWidth] = image.width
        properties[kCGImagePropertyPixelHeight] = image.height
        properties[kCGImagePropertyOrientation] = CGImagePropertyOrientation.up.rawValue
        properties[kCGImagePropertyProfileName] = nil

        if var tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            tiff[kCGImagePropertyTIFFOrientation] = CGImagePropertyOrientation.up.rawValue
            properties[kCGImagePropertyTIFFDictionary] = tiff
        }

        if var exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            exif[kCGImagePropertyExifPixelXDimension] = image.width
            exif[kCGImagePropertyExifPixelYDimension] = image.height
            exif[kCGImagePropertyExifColorSpace] = Constants.exifSRGB
            properties[kCGImagePropertyExifDictionary] = exif
        }

        return properties
    }

}
