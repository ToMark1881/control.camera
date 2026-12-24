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

    var image: CIImage {
        switch self {
        case .displayReferred(let image, _), .sceneLinear(let image):
            return image
        }
    }

    func cropped(to rect: CGRect) -> PipelineSource {
        switch self {
        case .displayReferred(let image, let transfer):
            return .displayReferred(image.cropped(to: rect), transfer: transfer)
        case .sceneLinear(let image):
            return .sceneLinear(image.cropped(to: rect))
        }
    }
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

    /// One frame, the same for the preview and the photo: form crop ->
    /// recipe graph -> channel curves and black and white -> frame.
    /// The source must be upright. The result holds sRGB codes, so it has
    /// to be rendered without a color space
    func makeImage(from source: PipelineSource, settings: PipelineSettings) -> CIImage

    /// Writes the codes of a pipeline image into a Metal texture as they are
    func render(_ image: CIImage, to texture: MTLTexture, commandBuffer: MTLCommandBuffer)

    /// Renders a pipeline image for a photo file: 8-bit sRGB, opaque
    func makeCGImage(from image: CIImage) -> CGImage?

    /// A solid color that Core Image writes as the sRGB codes of `color`
    func codesColor(_ color: CGColor) -> CGColor
}

class CameraPipelineServiceImplementation: CameraPipelineService {

    // MARK: - Injected

    var croppingService: CroppingService!
    var colorCorrectionApplyingService: ColorCorrectionApplyingService!
    var frameApplyingService: FrameApplyingService!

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

    func makeImage(from source: PipelineSource, settings: PipelineSettings) -> CIImage {
        // The crop goes first, so the grain and the glow are scaled by the
        // final composition and not by the full sensor frame
        var image = makeImage(from: source.cropped(to: cropRect(in: source.image.extent, settings: settings)),
                              recipe: settings.recipe)

        if !settings.channels.isNeutral || settings.isBlackWhiteActive {
            // These effects were designed for the 0...1 range, and from
            // here on the pixels are display codes
            image = image.applyingFilter("CIColorClamp")
            image = colorCorrectionApplyingService.applyCorrection(settings.channels, to: image)

            if settings.isBlackWhiteActive {
                image = colorCorrectionApplyingService.applyMonochrome(to: image)
            }
        }

        if settings.frameRelativeWidth > 0 {
            image = frameApplyingService.applyFrame(to: image,
                                                    relativeWidth: settings.frameRelativeWidth,
                                                    color: codesColor(settings.frameColor))
        }

        return image
    }

    func render(_ image: CIImage, to texture: MTLTexture, commandBuffer: MTLCommandBuffer) {
        let destination = CIRenderDestination(mtlTexture: texture, commandBuffer: commandBuffer)
        destination.colorSpace = nil

        do {
            try context.startTask(toRender: image, to: destination)
        } catch {
            Logger.shared.log(error, descriptions: "CameraPipelineService: cannot render to texture")
        }
    }

    func makeCGImage(from image: CIImage) -> CGImage? {
        let extent = image.extent.integral
        let width = Int(extent.width)
        let height = Int(extent.height)
        let rowBytes = width * 4

        // ponytail: the whole frame sits in memory (4 bytes per pixel,
        // 192 MB at 48 MP); render in tiles if that ever hits the limit
        guard width > 0, height > 0,
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let bitmap = NSMutableData(length: rowBytes * height) else {
            return nil
        }

        context.render(image,
                       toBitmap: bitmap.mutableBytes,
                       rowBytes: rowBytes,
                       bounds: extent,
                       format: .RGBA8,
                       colorSpace: nil)

        guard let provider = CGDataProvider(data: bitmap) else {
            return nil
        }

        // The pipeline output is opaque, and a file without an alpha
        // channel is smaller and cheaper to decode
        return CGImage(width: width,
                       height: height,
                       bitsPerComponent: 8,
                       bitsPerPixel: 32,
                       bytesPerRow: rowBytes,
                       space: colorSpace,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                       provider: provider,
                       decode: nil,
                       shouldInterpolate: false,
                       intent: .defaultIntent)
    }

    /// The codes are tagged with the working space, so they pass unchanged
    func codesColor(_ color: CGColor) -> CGColor {
        guard let sRGB = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = color.converted(to: sRGB, intent: .defaultIntent, options: nil),
              let components = converted.components,
              let codes = CGColor(colorSpace: workingColorSpace, components: components) else {
            return color
        }

        return codes
    }

    /// The recipe graph alone. The result holds sRGB codes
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

        // Scene light has no white point: without a look its highlights
        // would clip at display white, so the neutral look rolls them off
        var recipe = recipe

        if case .sceneLinear = source, recipe.look == nil {
            recipe.look = .neutral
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

    func cropRect(in extent: CGRect, settings: PipelineSettings) -> CGRect {
        guard let rect = settings.cropRect else {
            return croppingService.crop(size: extent.size, for: settings.aspectRatio)
                .offsetBy(dx: extent.minX, dy: extent.minY)
        }

        // Core Image counts from the bottom. Whole pixels keep the edges sharp
        return CGRect(x: extent.minX + rect.minX * extent.width,
                      y: extent.maxY - rect.maxY * extent.height,
                      width: rect.width * extent.width,
                      height: rect.height * extent.height)
            .integral
            .intersection(extent)
    }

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
