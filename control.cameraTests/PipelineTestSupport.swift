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

/// A linear DNG of one gray level, like ProRAW: optionally with a profile
/// gain map that multiplies every pixel, or with light above display white
enum TestDNG {

    static func make(level: Double, gain: Float? = nil, baselineExposure: Int32 = 0) -> Data {
        let width = 240
        let height = 320
        let pixels = bytes([UInt16](repeating: UInt16(level * 65535), count: width * height * 3))
        // XYZ to linear sRGB, 1/10000
        let colorMatrix: [Int32] = [32406, -15372, -4986, -9689, 18758, 415, 557, -2040, 10570]

        // Tag, TIFF type, count, value. The tags must go in ascending order
        var entries: [(tag: UInt16, type: UInt16, count: Int, value: Data)] = [
            (254, 4, 1, bytes([UInt32(0)])),
            (256, 4, 1, bytes([UInt32(width)])),
            (257, 4, 1, bytes([UInt32(height)])),
            (258, 3, 3, bytes([UInt16](repeating: 16, count: 3))),
            (259, 3, 1, bytes([UInt16(1)])),
            (262, 3, 1, bytes([UInt16(34892)])),
            (273, 4, 1, Data()),
            (274, 3, 1, bytes([UInt16(1)])),
            (277, 3, 1, bytes([UInt16(3)])),
            (278, 4, 1, bytes([UInt32(height)])),
            (279, 4, 1, bytes([UInt32(pixels.count)])),
            (284, 3, 1, bytes([UInt16(1)])),
            (50706, 1, 4, Data([1, 6, 0, 0])),
            (50707, 1, 4, Data([1, 4, 0, 0])),
            (50708, 2, 5, Data("Test\0".utf8)),
            (50717, 4, 3, bytes([UInt32](repeating: 65535, count: 3))),
            (50721, 10, 9, bytes(colorMatrix.flatMap({ [$0, 10000] as [Int32] }))),
            (50728, 5, 3, bytes([UInt32](repeating: 1, count: 6))),
            (50730, 10, 1, bytes([baselineExposure, 1])),
            (50778, 3, 1, bytes([UInt16(21)]))
        ]

        if let gain = gain {
            // 2 x 2 points over the whole frame, the same gain for any input
            let map = bytes([UInt32(2), 2]) + bytes([1.0, 1.0, 0.0, 0.0]) + bytes([UInt32(2)])
                + bytes([Float](arrayLiteral: 0.2126, 0.7152, 0.0722, 0, 0))
                + bytes([Float](repeating: gain, count: 8))
            entries.append((52525, 7, map.count, map))
        }

        let valuesOffset = 8 + 2 + entries.count * 12 + 4
        let pixelsOffset = valuesOffset + entries.filter({ $0.value.count > 4 }).reduce(0) { $0 + $1.value.count + $1.value.count % 2 }
        var directory = bytes([UInt16(entries.count)])
        var values = Data()

        for entry in entries {
            directory += bytes([entry.tag, entry.type]) + bytes([UInt32(entry.count)])

            if entry.tag == 273 {
                directory += bytes([UInt32(pixelsOffset)])
            } else if entry.value.count <= 4 {
                directory += entry.value + Data(count: 4 - entry.value.count)
            } else {
                directory += bytes([UInt32(valuesOffset + values.count)])
                values += entry.value + Data(count: entry.value.count % 2)
            }
        }

        return Data("II".utf8) + bytes([UInt16(42)]) + bytes([UInt32(8)])
            + directory + Data(count: 4) + values + pixels
    }

    private static func bytes<T>(_ values: [T]) -> Data {
        return values.withUnsafeBufferPointer { Data(buffer: $0) }
    }

}
