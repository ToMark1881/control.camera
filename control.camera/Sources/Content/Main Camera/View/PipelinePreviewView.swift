//
//  PipelinePreviewView.swift
//  control.camera
//

import UIKit
import Metal
import QuartzCore

/// Metal surface of the new pipeline preview. It only hands out drawables:
/// what gets drawn is decided by PipelinePreviewService, which renders
/// through the shared pipeline context.
/// The pixels are 8-bit sRGB codes, the same that go into the photo
class PipelinePreviewView: UIView {

    override class var layerClass: AnyClass {
        return CAMetalLayer.self
    }

    // Set once on the main thread, then only read from the video queue
    private var metalLayer: CAMetalLayer?
    private var commandQueue: MTLCommandQueue?

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        let scale = window?.screen.scale ?? traitCollection.displayScale
        metalLayer?.drawableSize = CGSize(width: bounds.width * scale, height: bounds.height * scale)
    }

    /// Thread-safe, can be called from the video output queue.
    /// `draw` fills the texture of the next drawable, then it is presented.
    /// - Returns: false when there was nothing to draw into
    @discardableResult
    func present(_ draw: (MTLTexture, MTLCommandBuffer) -> Void,
                 completion: (() -> Void)? = nil) -> Bool {
        guard let drawable = metalLayer?.nextDrawable(),
              let commandBuffer = commandQueue?.makeCommandBuffer() else {
            return false
        }

        draw(drawable.texture, commandBuffer)

        if let completion = completion {
            commandBuffer.addCompletedHandler { _ in completion() }
        }

        commandBuffer.present(drawable)
        commandBuffer.commit()

        return true
    }

}

private extension PipelinePreviewView {

    func commonInit() {
        isUserInteractionEnabled = false
        backgroundColor = .black

        guard let metalLayer = layer as? CAMetalLayer,
              let device = MTLCreateSystemDefaultDevice() else {
            return
        }

        metalLayer.device = device
        metalLayer.pixelFormat = .bgra8Unorm
        metalLayer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        // Core Image renders with a compute pass, which needs a writable texture
        metalLayer.framebufferOnly = false
        metalLayer.isOpaque = true

        self.metalLayer = metalLayer
        commandQueue = device.makeCommandQueue()
    }

}
