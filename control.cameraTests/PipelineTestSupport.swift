//
//  PipelineTestSupport.swift
//  control.cameraTests
//

import CoreImage
import simd

typealias TestPixel = SIMD4<Float>

/// Float32 images that go through Core Image without any color conversion,
/// so a test reads back exactly what the pipeline math produced
enum TestImage {

    static func make(_ pixels: [TestPixel], width: Int) -> CIImage {
        return CIImage(bitmapData: pixels.withUnsafeBufferPointer { Data(buffer: $0) },
                       bytesPerRow: width * MemoryLayout<TestPixel>.stride,
                       size: CGSize(width: width, height: pixels.count / width),
                       format: .RGBAf,
                       colorSpace: nil)
    }

    static func render(_ image: CIImage, with context: CIContext) -> [TestPixel] {
        let width = Int(image.extent.width)
        let height = Int(image.extent.height)
        var pixels = [TestPixel](repeating: .zero, count: width * height)

        pixels.withUnsafeMutableBytes { buffer in
            guard let baseAddress = buffer.baseAddress else { return }

            context.render(image,
                           toBitmap: baseAddress,
                           rowBytes: width * MemoryLayout<TestPixel>.stride,
                           bounds: image.extent,
                           format: .RGBAf,
                           colorSpace: nil)
        }

        return pixels
    }

    static func maxDifference(_ lhs: [TestPixel], _ rhs: [TestPixel]) -> Float {
        guard lhs.count == rhs.count else { return .infinity }

        return zip(lhs, rhs).reduce(0) { max($0, simd_reduce_max(simd_abs($1.0 - $1.1))) }
    }

}
