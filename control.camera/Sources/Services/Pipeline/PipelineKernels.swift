//
//  PipelineKernels.swift
//  control.camera
//

import Foundation
import CoreImage

/// Typed access to the color kernels from PipelineKernels.ci.metal.
/// Every kernel is a pure per-pixel function of the working space values
/// (extended linear BT.2020), see zerocam-pipeline-spec.md for the math.
/// If a kernel cannot be loaded, the input image is returned untouched
enum PipelineKernels {

    // MARK: - Stage 1: input decoding

    /// Input transfer function of `decodeCodes`
    enum Transfer: Float {
        case sRGB = 0
        case bt709 = 1
        case gamma24 = 2
        case linear = 3
        case log4 = 4
    }

    static func decodeCodes(_ image: CIImage, transfer: Transfer) -> CIImage {
        return apply(.decodeCodes, to: image, [image, transfer.rawValue])
    }

    static func displayToWorking(_ image: CIImage) -> CIImage {
        return apply(.displayToWorking, to: image, [image])
    }

    // MARK: - Stage 2: scene tone

    /// - Parameters:
    ///   - exposure: stops (EV)
    ///   - gamma: midtone power, 1 is neutral
    ///   - shoulder: highlight recovery strength, 0 is neutral
    static func liveScene(_ image: CIImage, exposure: Float, gamma: Float, shoulder: Float) -> CIImage {
        return apply(.liveScene, to: image, [image, exposure, gamma, shoulder])
    }

    /// `k` > 1 lifts shadows and midtones, 1 is neutral
    static func zeroLift(_ image: CIImage, k: Float) -> CIImage {
        return apply(.zeroLift, to: image, [image, k])
    }

    /// Positive `shadows` deepen the shadows
    static func recipeTone(_ image: CIImage, highlights: Float, shadows: Float, chrome: Float) -> CIImage {
        return apply(.recipeTone, to: image, [image, highlights, shadows, chrome])
    }

    // MARK: - Stage 3: log encoding and look

    static func appleLogCodes(_ image: CIImage, wide: Bool = false) -> CIImage {
        return apply(.appleLogCodes, to: image, [image, Float(wide ? 1 : 0)])
    }

    static func appleLogTIFF(_ image: CIImage) -> CIImage {
        return apply(.appleLogTIFF, to: image, [image])
    }

    static func appleLogToLinear(_ image: CIImage) -> CIImage {
        return apply(.appleLogToLinear, to: image, [image])
    }

    static func zeroLogV1(_ image: CIImage) -> CIImage {
        return apply(.zeroLogV1, to: image, [image])
    }

    /// `amount` 0 returns `image`, 1 returns `other`
    static func blend(_ image: CIImage, with other: CIImage, amount: Float) -> CIImage {
        return apply(.blend, to: image, [image, other, amount])
    }

    // MARK: - Stage 4: bloom, halation and grain

    static func highlights(_ image: CIImage, threshold: Float) -> CIImage {
        return apply(.highlights, to: image, [image, threshold])
    }

    /// The part of `blurred` that spreads beyond `original`
    static func ring(blurred: CIImage, original: CIImage) -> CIImage {
        return apply(.ring, to: original, [blurred, original])
    }

    /// `grainSize` is the grain cell side in pixels of the rendered image
    static func finish(_ image: CIImage,
                       glow: CIImage,
                       halo: CIImage,
                       glowAmount: Float,
                       haloAmount: Float,
                       grainAmount: Float,
                       grainSize: Float) -> CIImage {
        return apply(.finish, to: image, [image, glow, halo, glowAmount, haloAmount, grainAmount, grainSize])
    }

    // MARK: - Stage 5: output encoding

    static func srgbCodes(_ image: CIImage) -> CIImage {
        return apply(.srgbCodes, to: image, [image])
    }

    static func linearSRGBCodes(_ image: CIImage) -> CIImage {
        return apply(.linearSRGBCodes, to: image, [image])
    }

}

// MARK: - Loading
private extension PipelineKernels {

    enum Name: String, CaseIterable {
        case decodeCodes
        case displayToWorking
        case liveScene
        case zeroLift
        case recipeTone
        case appleLogCodes
        case appleLogTIFF
        case appleLogToLinear
        case zeroLogV1
        case blend
        case highlights
        case ring
        case finish
        case srgbCodes
        case linearSRGBCodes
    }

    static let kernels: [Name: CIColorKernel] = {
        guard let url = Bundle.main.url(forResource: "default", withExtension: "metallib"),
              let data = try? Data(contentsOf: url) else {
            Logger.shared.log("PipelineKernels: default.metallib is missing")
            return [:]
        }

        var kernels = [Name: CIColorKernel]()

        for name in Name.allCases {
            do {
                kernels[name] = try CIColorKernel(functionName: name.rawValue, fromMetalLibraryData: data)
            } catch {
                Logger.shared.log(error, descriptions: "PipelineKernels: cannot load \(name.rawValue)")
            }
        }

        return kernels
    }()

    static func apply(_ name: Name, to image: CIImage, _ arguments: [Any]) -> CIImage {
        return kernels[name]?.apply(extent: image.extent, arguments: arguments) ?? image
    }

}
