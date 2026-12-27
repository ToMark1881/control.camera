//
//  PhotoSource.swift
//  control.camera
//

import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// What the editor changes before the pipeline: RAW gets it while it is being
/// developed, other photos as close to that as their pixels allow
struct PhotoDevelopment: Codable, Equatable {
    /// Stops on top of the exposure in the recipe
    var exposure: Float = 0
    /// nil keeps the photo as it was shot
    var whiteBalance: Recipe.WhiteBalance?
}

/// A photo file opened for rendering. Not thread safe: a RAW filter keeps
/// its state, so one source belongs to one queue
final class PhotoSource {

    enum SourceError: Error {
        case cannotReadSource
        case cannotDevelopRAW
    }

    let type: UTType
    let properties: [CFString: Any]

    var isRAW: Bool {
        return rawFilter != nil
    }

    /// nil when the photo does not say it
    var asShotTemperature: Float? {
        return isRAW ? asShot.temperature : nil
    }

    /// A processed photo does not say what light it was balanced for,
    /// so its white balance is changed relative to daylight
    static let referenceTemperature = Float(WhiteBalancePreset.daylight.temperature)

    private var rawFilter: CIRAWFilter?
    private var asShot: (temperature: Float, tint: Float) = (0, 0)
    private var photo = CIImage()
    private let isReduced: Bool
    private var developed: (development: PhotoDevelopment, image: CIImage)?

    /// - Parameter maxSide: the longer side of a copy for the screen, nil for full size
    init(data: Data, maxSide: CGFloat? = nil) throws {
        guard let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let identifier = CGImageSourceGetType(imageSource) as String?,
              let type = UTType(identifier),
              let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any] else {
            throw SourceError.cannotReadSource
        }

        self.type = type
        self.properties = properties
        isReduced = maxSide != nil

        if type.conforms(to: .rawImage) {
            guard let filter = CIRAWFilter(imageData: data, identifierHint: nil) else {
                throw SourceError.cannotDevelopRAW
            }

            let longerSide = max(filter.nativeSize.width, filter.nativeSize.height)

            if let maxSide = maxSide, longerSide > maxSide {
                filter.scaleFactor = Float(maxSide / longerSide)
            }

            asShot = (filter.neutralTemperature, filter.neutralTint)
            rawFilter = filter
        } else {
            photo = try PhotoSource.decode(data, imageSource: imageSource, maxSide: maxSide)
        }
    }

    /// Upright and linear in the working space of the pipeline context.
    /// The exposure of a photo that is not RAW is left to the pipeline
    func image(for development: PhotoDevelopment) throws -> CIImage {
        guard let filter = rawFilter else {
            return balanced(photo, for: development.whiteBalance)
        }

        if let developed = developed, developed.development == development {
            return developed.image
        }

        // Everything else stays at its default: that is the tone curve and
        // the gain map that ProRAW, stored dark, relies on. A photo right
        // from the camera is developed with nothing but the defaults
        if developed != nil || development != PhotoDevelopment() {
            filter.exposure = development.exposure
            filter.neutralTemperature = development.whiteBalance?.temperature ?? asShot.temperature
            filter.neutralTint = development.whiteBalance?.tint ?? asShot.tint
        }

        guard var image = filter.outputImage else {
            throw SourceError.cannotDevelopRAW
        }

        // On the screen the other dials must not develop RAW again
        if isReduced {
            image = image.insertingIntermediate(cache: true)
        }

        developed = (development, image)

        return image
    }

}

private extension PhotoSource {

    /// Core Image converts the colors from the profile of the file, and HDR
    /// becomes a regular photo
    static func decode(_ data: Data, imageSource: CGImageSource, maxSide: CGFloat?) throws -> CIImage {
        let image: CIImage?

        if let maxSide = maxSide {
            let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                            kCGImageSourceCreateThumbnailWithTransform: true,
                                            kCGImageSourceShouldCacheImmediately: true,
                                            kCGImageSourceThumbnailMaxPixelSize: maxSide]

            image = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary)
                .map({ CIImage(cgImage: $0, options: [.toneMapHDRtoSDR: true]) })
        } else {
            image = CIImage(data: data, options: [.applyOrientationProperty: true, .toneMapHDRtoSDR: true])
        }

        guard let image = image else {
            throw SourceError.cannotReadSource
        }

        return image
    }

    func balanced(_ image: CIImage, for whiteBalance: Recipe.WhiteBalance?) -> CIImage {
        guard let whiteBalance = whiteBalance else {
            return image
        }

        let neutral = CIVector(x: CGFloat(whiteBalance.temperature), y: CGFloat(whiteBalance.tint ?? 0))
        let target = CIVector(x: CGFloat(PhotoSource.referenceTemperature), y: 0)

        return image.applyingFilter("CITemperatureAndTint", parameters: ["inputNeutral": neutral,
                                                                         "inputTargetNeutral": target])
    }

}
