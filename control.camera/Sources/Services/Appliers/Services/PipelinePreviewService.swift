//
//  PipelinePreviewService.swift
//  control.camera
//

import Foundation
import AVFoundation
import CoreImage
import Metal
import QuartzCore
import os

/// The live preview of the new pipeline (FeatureFlags.isNewPipelineEnabled).
/// Unlike LivePreviewEffectsServiceImplementation it is always on: every
/// video frame goes through the same graph that develops the photo
class PipelinePreviewService: NSObject, LivePreviewEffectsService {

    // MARK: - Injected

    weak var view: CameraViewConfiguration!
    weak var camera: CameraConfiguration!
    var settingsStorage: CameraSettingsStorage!
    var pipelineService: CameraPipelineService!

    // MARK: - Private

    private enum Constants {
        static let lumaInterval: CFTimeInterval = 0.25
    }

    /// Video queue only
    private var lastLumaTime: CFTimeInterval = 0.0

    private let stateLock = NSLock()
    private var settings = PipelineSettings()
    private var needsReveal = true

    private weak var renderView: PipelinePreviewView?

    /// Frame time in Instruments: os_signpost, category "Preview"
    private let signposter = OSSignposter(subsystem: Bundle.main.bundleIdentifier ?? "control.camera",
                                          category: "Preview")

    func refresh() {
        preview(settingsStorage)
    }

    func preview(_ storage: CameraSettingsStorage) {
        let newSettings = PipelineSettings(storage: storage)

        renderView = view?.cameraContainerView.pipelinePreviewView

        stateLock.lock()
        settings = newSettings
        stateLock.unlock()

        camera?.setLivePreviewEffects(active: true)
    }

}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate
extension PipelinePreviewService: AVCaptureVideoDataOutputSampleBufferDelegate {

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let renderView = renderView,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }

        stateLock.lock()
        let settings = self.settings
        stateLock.unlock()

        let frameInterval = signposter.beginInterval("Frame")

        // The frame is read as raw codes, the graph decodes them itself.
        // The sRGB transfer for camera frames is an assumption
        let frame = CIImage(cvPixelBuffer: pixelBuffer, options: [.colorSpace: NSNull()])
        let image = pipelineService.makeImage(from: .displayReferred(frame, transfer: .sRGB),
                                              settings: settings)
        let isFramed = settings.frameRelativeWidth > 0

        let isDrawn = renderView.present({ texture, commandBuffer in
            let bounds = CGRect(x: 0, y: 0, width: texture.width, height: texture.height)
            var composed = scaled(image, into: bounds, fill: !isFramed)

            if isFramed {
                // A framed photo has its own aspect, so it is shown whole
                // over a background of the frame color
                let background = CIImage(color: CIColor(cgColor: pipelineService.codesColor(settings.frameColor)))
                composed = composed.composited(over: background.cropped(to: bounds))
            }

            pipelineService.render(composed, to: texture, commandBuffer: commandBuffer)
            reportLumaIfNeeded(of: texture, commandBuffer: commandBuffer)
        }, completion: { [signposter] in
            signposter.endInterval("Frame", frameInterval)
        })

        if isDrawn {
            revealRenderViewIfNeeded()
        } else {
            signposter.endInterval("Frame", frameInterval)
        }
    }

}

// MARK: - Luma of the preview
extension PipelinePreviewService {

    /// Scales the drawn frame down to the grid of the luma map with the same
    /// command buffer, so nothing waits for the GPU
    /// - Parameter completion: called on a Metal queue
    func sampleLuma(of texture: MTLTexture,
                    commandBuffer: MTLCommandBuffer,
                    completion: @escaping (PreviewLumaMap) -> Void) {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm,
                                                                  width: PreviewLumaMap.columns,
                                                                  height: PreviewLumaMap.rows,
                                                                  mipmapped: false)
        descriptor.usage = [.shaderRead, .shaderWrite, .renderTarget]
        descriptor.storageMode = .shared

        guard let frame = CIImage(mtlTexture: texture, options: [.colorSpace: NSNull()]),
              let lumaTexture = texture.device.makeTexture(descriptor: descriptor) else {
            return
        }

        let bounds = CGRect(x: 0, y: 0, width: PreviewLumaMap.columns, height: PreviewLumaMap.rows)
        let scale = CGAffineTransform(scaleX: bounds.width / frame.extent.width,
                                      y: bounds.height / frame.extent.height)

        // Core Image reads a texture and writes it back in the same row order,
        // so the first row of the grid stays the top of the screen
        pipelineService.render(frame.transformed(by: scale, highQualityDownsample: true).cropped(to: bounds),
                               to: lumaTexture,
                               commandBuffer: commandBuffer)

        commandBuffer.addCompletedHandler { _ in
            completion(PreviewLumaMap(texture: lumaTexture))
        }
    }

}

private extension PipelinePreviewService {

    func reportLumaIfNeeded(of texture: MTLTexture, commandBuffer: MTLCommandBuffer) {
        let time = CACurrentMediaTime()

        guard time - lastLumaTime >= Constants.lumaInterval else { return }

        lastLumaTime = time

        sampleLuma(of: texture, commandBuffer: commandBuffer) { [weak self] lumaMap in
            DispatchQueue.main.async {
                self?.view?.updateControlsBacking(with: lumaMap)
            }
        }
    }

    /// Aspect fill mirrors the resizeAspectFill gravity of the camera layer
    func scaled(_ image: CIImage, into bounds: CGRect, fill: Bool) -> CIImage {
        let extent = image.extent

        guard extent.width > 0, extent.height > 0 else {
            return image
        }

        let ratios = (bounds.width / extent.width, bounds.height / extent.height)
        let scale = fill ? max(ratios.0, ratios.1) : min(ratios.0, ratios.1)
        let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        return scaled
            .transformed(by: CGAffineTransform(translationX: bounds.midX - scaled.extent.midX,
                                               y: bounds.midY - scaled.extent.midY))
            .cropped(to: bounds)
    }

    /// The render view is unhidden only after the first frame is drawn,
    /// so the system preview layer covers the start without a black flash
    func revealRenderViewIfNeeded() {
        stateLock.lock()
        let shouldReveal = needsReveal
        needsReveal = false
        stateLock.unlock()

        guard shouldReveal else { return }

        DispatchQueue.main.async { [weak self] in
            self?.view?.cameraContainerView.setPipelinePreview(visible: true)
        }
    }

}
