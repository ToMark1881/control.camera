//
//  PhotoPreviewService.swift
//  control.camera
//

import CoreImage
import Metal
import UIKit

/// What the editor has to know about the photo it has opened
struct PreviewedPhoto {
    /// The size of the copy for the screen, only the proportions matter
    let size: CGSize
    let isRAW: Bool
    let asShotTemperature: Float?
}

/// Draws the photo of the editor with the same code that makes its file
protocol PhotoPreviewService: AnyObject {
    /// Called once on the main thread, when the photo is on the screen
    var onFirstDraw: (() -> Void)? { get set }

    /// - Parameter completion: called on the main thread, the image is a small original
    func open(_ data: Data, completion: @escaping (Result<(photo: PreviewedPhoto, thumbnail: UIImage?), Error>) -> Void)
    /// Only the last of the waiting looks is drawn
    /// - Parameter showsSurroundings: the part of the photo that is cut off is seen around the frame
    func draw(development: PhotoDevelopment, settings: PipelineSettings, showsSurroundings: Bool)
    /// The view has got another size
    func redraw()
}

final class PhotoPreviewServiceImplementation: PhotoPreviewService {

    private enum Constants {
        /// Enough for the widest iPhone screen
        static let maxSide: CGFloat = 2_048.0
        static let thumbnailSide: CGFloat = 320.0
        /// In points, as the view has it
        static let cornerRadius: CGFloat = 10.0
        static let surroundingsBrightness: CGFloat = 0.3
        static let wholePhoto = CGRect(x: 0.0, y: 0.0, width: 1.0, height: 1.0)
    }

    private struct Look {
        let development: PhotoDevelopment
        let settings: PipelineSettings
        let showsSurroundings: Bool
    }

    // MARK: - Injected

    weak var previewView: PipelinePreviewView?
    var photoRenderingService: PhotoRenderingService!
    var pipelineService: CameraPipelineService!

    var onFirstDraw: (() -> Void)?

    // MARK: - Private

    private let queue = DispatchQueue(label: "control.camera.photoPreview", qos: .userInteractive)
    private let displayScale = UIScreen.main.scale

    /// Queue only
    private var source: PhotoSource?
    private var hasDrawn = false

    /// Main thread only
    private var lastLook: Look?

    private let lookLock = NSLock()
    private var waitingLook: Look?

    func open(_ data: Data, completion: @escaping (Result<(photo: PreviewedPhoto, thumbnail: UIImage?), Error>) -> Void) {
        queue.async { [weak self] in
            guard let self = self else { return }

            let result = Result { try self.open(data) }

            DispatchQueue.main.async {
                completion(result)
            }
        }
    }

    func draw(development: PhotoDevelopment, settings: PipelineSettings, showsSurroundings: Bool) {
        let look = Look(development: development, settings: settings, showsSurroundings: showsSurroundings)
        lastLook = look

        lookLock.lock()
        let isScheduled = waitingLook != nil
        waitingLook = look
        lookLock.unlock()

        guard !isScheduled else { return }

        queue.async { [weak self] in
            self?.drawWaitingLook()
        }
    }

    func redraw() {
        lastLook.map({
            draw(development: $0.development, settings: $0.settings, showsSurroundings: $0.showsSurroundings)
        })
    }

}

// MARK: - Queue
private extension PhotoPreviewServiceImplementation {

    func open(_ data: Data) throws -> (photo: PreviewedPhoto, thumbnail: UIImage?) {
        let source = try PhotoSource(data: data, maxSide: Constants.maxSide)
        let size = try source.image(for: PhotoDevelopment()).extent.size

        var settings = PipelineSettings()
        settings.cropRect = Constants.wholePhoto

        let original = try photoRenderingService.makeImage(from: source,
                                                           development: PhotoDevelopment(),
                                                           settings: settings)
        let thumbnailSize = CGSize(width: Constants.thumbnailSide, height: Constants.thumbnailSide)
        let thumbnail = fitted(original, into: CGRect(origin: .zero, size: thumbnailSize))

        self.source = source

        return (PreviewedPhoto(size: size, isRAW: source.isRAW, asShotTemperature: source.asShotTemperature),
                pipelineService.makeCGImage(from: thumbnail).map({ UIImage(cgImage: $0) }))
    }

    func drawWaitingLook() {
        lookLock.lock()
        let look = waitingLook
        waitingLook = nil
        lookLock.unlock()

        guard let look = look, let source = source, let previewView = previewView else { return }

        do {
            let image = try photoRenderingService.makeImage(from: source,
                                                            development: look.development,
                                                            settings: look.settings)
            let wholeImage = look.showsSurroundings ? try makeWholeImage(from: source, look: look) : nil
            let isDrawn = previewView.present({ texture, commandBuffer in
                let bounds = CGRect(x: 0, y: 0, width: texture.width, height: texture.height)

                let frame = wholeImage.map({
                    framed(image, over: $0, cropRect: look.settings.cropRect ?? Constants.wholePhoto, in: bounds)
                })

                pipelineService.render(frame ?? composed(image, in: bounds), to: texture, commandBuffer: commandBuffer)
            })

            if isDrawn, !hasDrawn {
                hasDrawn = true
                DispatchQueue.main.async { [weak self] in
                    self?.onFirstDraw?()
                }
            }
        } catch {
            Logger.shared.log(error, descriptions: "PhotoPreviewService: cannot draw the photo")
        }
    }

    private func makeWholeImage(from source: PhotoSource, look: Look) throws -> CIImage {
        var settings = look.settings
        settings.cropRect = Constants.wholePhoto

        return try photoRenderingService.makeImage(from: source, development: look.development, settings: settings)
    }

    /// The dimmed photo lies under the part of it that is kept, both in one scale
    func framed(_ image: CIImage, over wholeImage: CIImage, cropRect: CGRect, in bounds: CGRect) -> CIImage {
        let photo = fitted(image, into: bounds)
        let size = wholeImage.extent.size
        let scale = photo.extent.width / (cropRect.width * size.width)
        let brightness = Constants.surroundingsBrightness
        // Core Image counts from the bottom
        let surroundings = wholeImage
            .transformed(by: CGAffineTransform(translationX: -wholeImage.extent.minX, y: -wholeImage.extent.minY))
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale), highQualityDownsample: true)
            .transformed(by: CGAffineTransform(translationX: photo.extent.minX - cropRect.minX * size.width * scale,
                                               y: photo.extent.minY - (1.0 - cropRect.maxY) * size.height * scale))
            .applyingFilter("CIColorMatrix", parameters: ["inputRVector": CIVector(x: brightness, y: 0, z: 0, w: 0),
                                                          "inputGVector": CIVector(x: 0, y: brightness, z: 0, w: 0),
                                                          "inputBVector": CIVector(x: 0, y: 0, z: brightness, w: 0)])

        return photo
            .composited(over: surroundings)
            .composited(over: CIImage(color: .black))
            .cropped(to: bounds)
    }

    func composed(_ image: CIImage, in bounds: CGRect) -> CIImage {
        let photo = fitted(image, into: bounds)
        let mask = CIFilter(name: "CIRoundedRectangleGenerator",
                            parameters: ["inputExtent": CIVector(cgRect: photo.extent),
                                         kCIInputRadiusKey: Constants.cornerRadius * displayScale,
                                         kCIInputColorKey: CIColor.white])?.outputImage
        let black = CIImage(color: .black).cropped(to: bounds)

        guard let mask = mask else { return photo.composited(over: black) }

        return photo.applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: black,
                                                                    kCIInputMaskImageKey: mask])
            .cropped(to: bounds)
    }

    func fitted(_ image: CIImage, into bounds: CGRect) -> CIImage {
        let extent = image.extent

        guard extent.width > 0.0, extent.height > 0.0 else { return image }

        let scale = min(bounds.width / extent.width, bounds.height / extent.height)
        let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale), highQualityDownsample: true)

        return scaled.transformed(by: CGAffineTransform(translationX: (bounds.midX - scaled.extent.midX).rounded(),
                                                        y: (bounds.midY - scaled.extent.midY).rounded()))
    }

}
