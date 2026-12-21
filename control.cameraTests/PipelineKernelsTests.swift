//
//  PipelineKernelsTests.swift
//  control.cameraTests
//

import XCTest
import CoreImage
import simd
@testable import control_camera

private typealias Pixel = SIMD4<Float>

/// Formula checks from the acceptance list of zerocam-pipeline-spec.md.
/// The kernels are rendered without color management into float32 pixels,
/// so the values that come back are exactly what the kernel math produced
final class PipelineKernelsTests: XCTestCase {

    private let context = CIContext(options: [
        .workingColorSpace: NSNull(),
        .outputColorSpace: NSNull(),
        .workingFormat: NSNumber(value: CIFormat.RGBAf.rawValue)
    ])

    // MARK: - CPU reference

    func testAppleLogRoundTripOnCPU() {
        var maxError: Float = 0

        for step in 0...10_000 {
            let x = Float(step) / 1_000
            maxError = max(maxError, abs(ColorMath.appleLogDecode(ColorMath.appleLogEncode(x)) - x))
        }

        XCTAssertLessThan(maxError, 1e-4)
    }

    func testGamutMatricesAreInverse() {
        let product = ColorMath.bt709ToBT2020 * ColorMath.bt2020ToBT709
        let identity = matrix_identity_float3x3

        for column in 0..<3 {
            for row in 0..<3 {
                XCTAssertEqual(product[column][row], identity[column][row], accuracy: 1e-3)
            }
        }
    }

    // MARK: - Apple Log kernels

    func testAppleLogKernelMatchesCPU() {
        let input = ramp(upTo: 10)
        let output = render(PipelineKernels.appleLogCodes(image(input)))
        let expected = input.map { mapRGB($0, ColorMath.appleLogEncode) }

        XCTAssertLessThan(maxDifference(output, expected), 1e-4)
    }

    func testAppleLogKernelsRoundTrip() {
        let input = ramp(upTo: 10)
        let encoded = PipelineKernels.appleLogCodes(image(input))
        let output = render(PipelineKernels.appleLogToLinear(encoded))

        XCTAssertLessThan(maxDifference(output, input), 1e-4)
    }

    // MARK: - Output and input codes

    func testSRGBCodesRoundTrip() {
        // Colors inside the BT.709 gamut, expressed in the BT.2020 working space
        let input = ramp(upTo: 1).map { pixel -> Pixel in
            let rgb = ColorMath.bt709ToBT2020 * SIMD3(pixel.x, pixel.y, pixel.z)
            return Pixel(rgb.x, rgb.y, rgb.z, 1)
        }

        let codes = PipelineKernels.srgbCodes(image(input))
        let output = render(PipelineKernels.decodeCodes(codes, transfer: .sRGB))

        XCTAssertLessThan(maxDifference(output, input), 1e-3)
    }

    // MARK: - Tone kernels

    func testZeroLiftKeepsEndpoints() {
        let endpoints = [Pixel(0, 0, 0, 1), Pixel(1, 1, 1, 1)]

        for k: Float in [0.5, 2, 4] {
            let output = render(PipelineKernels.zeroLift(image(endpoints), k: k))
            XCTAssertLessThan(maxDifference(output, endpoints), 1e-5, "k = \(k)")
        }
    }

    func testNeutralParametersAreIdentity() {
        let input = ramp(upTo: 2)
        let source = image(input)

        let outputs: [(String, CIImage)] = [
            ("zeroLift", PipelineKernels.zeroLift(source, k: 1)),
            ("recipeTone", PipelineKernels.recipeTone(source, highlights: 0, shadows: 0, chrome: 0)),
            ("liveScene", PipelineKernels.liveScene(source, exposure: 0, gamma: 1, shoulder: 0)),
            ("finish", PipelineKernels.finish(source,
                                              glow: source,
                                              halo: source,
                                              glowAmount: 0,
                                              haloAmount: 0,
                                              grainAmount: 0,
                                              grainSize: 1))
        ]

        for (name, output) in outputs {
            XCTAssertLessThan(maxDifference(render(output), input), 1e-4, name)
        }
    }

    func testBlendEndpoints() {
        let a = ramp(upTo: 2)
        let b = a.map { Pixel(1 - $0.x, $0.y * 0.5, $0.z + 0.25, 1) }

        let atZero = render(PipelineKernels.blend(image(a), with: image(b), amount: 0))
        let atOne = render(PipelineKernels.blend(image(a), with: image(b), amount: 1))

        XCTAssertLessThan(maxDifference(atZero, a), 1e-6)
        XCTAssertLessThan(maxDifference(atOne, b), 1e-6)
    }

    // MARK: - Grain

    func testGrainHasZeroMean() {
        let side = 512
        let gray: Float = 0.5
        let input = [Pixel](repeating: Pixel(gray, gray, gray, 1), count: side * side)
        let source = image(input, width: side)

        let output = render(PipelineKernels.finish(source,
                                                   glow: source,
                                                   halo: source,
                                                   glowAmount: 0,
                                                   haloAmount: 0,
                                                   grainAmount: 1,
                                                   grainSize: 1))

        // out = gray + 0.15 * amount * n * sqrt(Y + 0.02), the BT.2020 luma
        // coefficients sum to 1, so Y == gray here
        let amplitude = Double(0.15 * (gray + 0.02).squareRoot())
        let noise = output.map { Double($0.x - gray) / amplitude }
        let mean = noise.reduce(0, +) / Double(noise.count)
        let variance = noise.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(noise.count)

        XCTAssertLessThan(abs(mean), 1e-3)
        // Uniform noise in -0.5...0.5 has a deviation of 0.289,
        // so the grain is really there
        XCTAssertEqual(variance.squareRoot(), 0.289, accuracy: 0.02)
    }

}

// MARK: - Rendering helpers
private extension PipelineKernelsTests {

    /// 1024 opaque pixels, channels cover 0...limit at different rates
    func ramp(upTo limit: Float) -> [Pixel] {
        return (0..<1024).map { index in
            let t = Float(index) / 1023
            return Pixel(t * limit, t * t * limit, (1 - t) * limit, 1)
        }
    }

    func image(_ pixels: [Pixel], width: Int? = nil) -> CIImage {
        let width = width ?? pixels.count
        let data = pixels.withUnsafeBufferPointer { Data(buffer: $0) }

        return CIImage(bitmapData: data,
                       bytesPerRow: width * MemoryLayout<Pixel>.stride,
                       size: CGSize(width: width, height: pixels.count / width),
                       format: .RGBAf,
                       colorSpace: nil)
    }

    func render(_ image: CIImage) -> [Pixel] {
        let width = Int(image.extent.width)
        let height = Int(image.extent.height)
        var pixels = [Pixel](repeating: .zero, count: width * height)

        pixels.withUnsafeMutableBytes { buffer in
            guard let baseAddress = buffer.baseAddress else { return }

            context.render(image,
                           toBitmap: baseAddress,
                           rowBytes: width * MemoryLayout<Pixel>.stride,
                           bounds: image.extent,
                           format: .RGBAf,
                           colorSpace: nil)
        }

        return pixels
    }

    func mapRGB(_ pixel: Pixel, _ transform: (Float) -> Float) -> Pixel {
        return Pixel(transform(pixel.x), transform(pixel.y), transform(pixel.z), pixel.w)
    }

    func maxDifference(_ lhs: [Pixel], _ rhs: [Pixel]) -> Float {
        guard lhs.count == rhs.count else { return .infinity }

        return zip(lhs, rhs).reduce(0) { max($0, simd_reduce_max(simd_abs($1.0 - $1.1))) }
    }

}
