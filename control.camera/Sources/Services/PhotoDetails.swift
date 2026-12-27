//
//  PhotoDetails.swift
//  control.camera
//

import ImageIO
import UniformTypeIdentifiers

/// How a photo was taken and what its file is like
struct PhotoDetails {

    private enum Constants {
        /// Focal lengths in the 35 mm equivalent, without the digital zoom
        static let ultraWideLimit = 20.0
        static let wideLimit = 45.0
        static let minimumBias = 0.05
        /// Longer exposures are shown in seconds
        static let fractionLimit = 0.3
        static let separator = " · "
    }

    let size: CGSize
    let isRAW: Bool

    // Not known when the file is only in iCloud or has no such metadata
    var format: String?
    var fileSize: Int?
    var cameraName: String?
    var lens: String?
    var iso: Int?
    var exposureDuration: Double?
    var exposureBias: Double?

    /// Of the numbers in the texts
    var locale = Locale.current

    /// "Wide · ISO 100 · 1/250 · +0.3 · HEIC"
    var shotDescription: String {
        let isBiased = abs(exposureBias ?? 0.0) >= Constants.minimumBias

        return [lens,
                iso.map({ "ISO \($0)" }),
                exposureDuration.flatMap(exposureText),
                isBiased ? exposureBias.map({ String(format: "%+.1f", locale: locale, $0) }) : nil,
                formatText].compactMap({ $0 }).joined(separator: Constants.separator)
    }

    /// "HEIC · 4032 × 3024 · 2.1 MB"
    var fileDescription: String {
        return [formatText,
                "\(Int(size.width)) × \(Int(size.height))",
                fileSize.map({ Int64($0).formatted(.byteCount(style: .file).locale(locale)) })]
            .compactMap({ $0 }).joined(separator: Constants.separator)
    }

    private var formatText: String? {
        return isRAW ? "RAW" : format
    }

    /// - Parameter properties: as ImageIO returns them
    mutating func read(_ properties: [CFString: Any], type: String?) {
        let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] ?? [:]
        let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] ?? [:]

        format = type.flatMap({ UTType($0)?.preferredFilenameExtension?.uppercased() })
        cameraName = tiff[kCGImagePropertyTIFFModel] as? String
        iso = (exif[kCGImagePropertyExifISOSpeedRatings] as? [Int])?.first
        exposureDuration = exif[kCGImagePropertyExifExposureTime] as? Double
        exposureBias = exif[kCGImagePropertyExifExposureBiasValue] as? Double
        lens = Self.lens(from: exif)
    }

    /// The names are the same as in the camera
    private static func lens(from exif: [CFString: Any]) -> String? {
        if (exif[kCGImagePropertyExifLensModel] as? String)?.contains("front") == true {
            return ControlType.device.title(ofValue: AvailableVideoDevice.DeviceType.front.title)
        }

        guard let focalLength = exif[kCGImagePropertyExifFocalLenIn35mmFilm] as? Double, focalLength > 0.0 else {
            return nil
        }

        let zoom = max(1.0, exif[kCGImagePropertyExifDigitalZoomRatio] as? Double ?? 1.0)
        let type: AvailableVideoDevice.DeviceType

        switch focalLength / zoom {
        case ..<Constants.ultraWideLimit:
            type = .ultraWide
        case ..<Constants.wideLimit:
            type = .wide
        default:
            type = .telephoto
        }

        return ControlType.device.title(ofValue: type.title)
    }

    private func exposureText(_ duration: Double) -> String? {
        guard duration > 0.0 else { return nil }

        guard duration >= Constants.fractionLimit else {
            return "1/\(Int((1.0 / duration).rounded()))"
        }

        return LS.Library.exposureSeconds(seconds: String(format: "%g", locale: locale, (duration * 10.0).rounded() / 10.0))
    }

}
