//
//  CameraPipelineService.swift
//  control.camera
//

import Foundation
import CoreImage
import Metal

/// What enters the pipeline. Images carry raw values: they must be created
/// without a color space, so Core Image converts nothing on the way in
enum PipelineSource {
    /// Display codes: a video frame or a decoded HEIC/JPEG
    case displayReferred(CIImage, transfer: PipelineKernels.Transfer)
    /// Scene-linear BT.2020, e.g. RAW developed by CIRAWFilter
    case sceneLinear(CIImage)
}

/// Values the reference spec leaves open. All of them are assumptions
struct PipelineConfig {

    static let `default` = PipelineConfig()

    /// Shorter image side that the pixel sizes below refer to. Radii and
    /// the grain cell are scaled by the real side, so the preview and
    /// the photo look the same at any resolution
    var referenceShortSide: CGFloat = 1500
    /// Gaussian radius of the bloom glow, reference pixels
    var bloomRadius: CGFloat = 18
    /// Gaussian radius of the halation ring, reference pixels
    var halationRadius: CGFloat = 30
    /// Extra `liveScene` shoulder for display-referred sources: unrolls the
    /// camera tone curve towards scene light. To be calibrated on a device
    /// against RAW
    var displayReferredShoulder: Float = 0

}

protocol CameraPipelineService {
    /// The only context that renders pipeline images
    /// (extended linear BT.2020, half float)
    var context: CIContext { get }

    /// The full graph for one frame. The result holds sRGB codes and has
    /// to be rendered without a color space
    func makeImage(from source: PipelineSource, recipe: Recipe) -> CIImage
}

class CameraPipelineServiceImplementation: CameraPipelineService {

    let context: CIContext

    private let config: PipelineConfig
    private let workingColorSpace: CGColorSpace

    init(config: PipelineConfig = .default) {
        // A system color space, available on every supported iOS version
        let workingColorSpace = CGColorSpace(name: CGColorSpace.extendedLinearITUR_2020)!
        let options: [CIContextOption: Any] = [
            .workingColorSpace: workingColorSpace,
            .workingFormat: NSNumber(value: CIFormat.RGBAh.rawValue),
            // Every frame is new, there is nothing to reuse between renders
            .cacheIntermediates: false,
            .name: "camera-pipeline"
        ]

        self.config = config
        self.workingColorSpace = workingColorSpace
        self.context = MTLCreateSystemDefaultDevice().map { CIContext(mtlDevice: $0, options: options) }
            ?? CIContext(options: options)
    }

    func makeImage(from source: PipelineSource, recipe: Recipe) -> CIImage {
        var image: CIImage
        var shoulder = recipe.shoulder

        // Stage 1: everything becomes linear BT.2020
        switch source {
        case .displayReferred(let codes, let transfer):
            image = PipelineKernels.decodeCodes(codes, transfer: transfer)
            shoulder += config.displayReferredShoulder
        case .sceneLinear(let linear):
            image = linear
        }

        // Stage 2: scene tone
        image = PipelineKernels.liveScene(image,
                                          exposure: recipe.exposure,
                                          gamma: recipe.gamma,
                                          shoulder: shoulder)
        image = PipelineKernels.zeroLift(image, k: recipe.lift)
        image = PipelineKernels.recipeTone(image,
                                           highlights: recipe.contrast + recipe.highlights,
                                           shadows: recipe.contrast + recipe.shadows,
                                           chrome: recipe.chrome)

        // Stage 3: look
        image = applyLook(to: image, recipe: recipe)

        // Stage 4: bloom, halation and grain
        image = applyGlowAndGrain(to: image, recipe: recipe)

        // Stage 5: output codes
        return PipelineKernels.srgbCodes(image)
    }

    /// Stage 4 on its own, linear BT.2020 in and out
    func applyGlowAndGrain(to image: CIImage, recipe: Recipe) -> CIImage {
        let extent = image.extent
        let scale = min(extent.width, extent.height) / config.referenceShortSide

        // With a zero amount the kernel ignores the layer,
        // so the image itself stands in for it
        var glow = image
        var halo = image

        if recipe.bloomAmount > 0 || recipe.halationAmount > 0 {
            let highlights = PipelineKernels.highlights(image, threshold: recipe.bloomThreshold)

            if recipe.bloomAmount > 0 {
                glow = blurred(highlights, radius: config.bloomRadius * scale)
            }

            if recipe.halationAmount > 0 {
                halo = PipelineKernels.ring(blurred: blurred(highlights, radius: config.halationRadius * scale),
                                            original: highlights)
            }
        }

        return PipelineKernels.finish(image,
                                      glow: glow,
                                      halo: halo,
                                      glowAmount: recipe.bloomAmount,
                                      haloAmount: recipe.halationAmount,
                                      grainAmount: recipe.grainAmount,
                                      grainSize: Float(max(CGFloat(recipe.grainSize) * scale, 1)))
    }

}

private extension CameraPipelineServiceImplementation {

    func applyLook(to image: CIImage, recipe: Recipe) -> CIImage {
        guard let look = recipe.look, recipe.lookStrength > 0 else {
            return image
        }

        let codes = look.lut.apply(to: PipelineKernels.appleLogCodes(image), colorSpace: workingColorSpace)
        let graded = PipelineKernels.displayToWorking(codes)

        return recipe.lookStrength < 1
            ? PipelineKernels.blend(image, with: graded, amount: recipe.lookStrength)
            : graded
    }

    func blurred(_ image: CIImage, radius: CGFloat) -> CIImage {
        // Clamping keeps the frame edges from fading into transparency
        return image
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])
            .cropped(to: image.extent)
    }

}
