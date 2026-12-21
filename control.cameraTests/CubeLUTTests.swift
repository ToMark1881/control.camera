//
//  CubeLUTTests.swift
//  control.cameraTests
//

import XCTest
import CoreImage
import simd
@testable import control_camera

final class CubeLUTTests: XCTestCase {

    // MARK: - .cube files

    func testCubeFileRoundTrip() throws {
        let lut = CubeLUT.neutral(dimension: 5)
        let parsed = try CubeLUT(cubeFileText: lut.cubeFileText(title: "Neutral"))

        XCTAssertEqual(parsed.dimension, lut.dimension)

        let difference = zip(floats(lut.data), floats(parsed.data)).reduce(Float(0)) { max($0, abs($1.0 - $1.1)) }
        XCTAssertLessThan(difference, 1e-6)
    }

    func testParserAcceptsCommentsAndDefaultDomain() throws {
        let text = """
        # Created for a test\r
        TITLE "Two by two"\r
        LUT_3D_SIZE 2\r
        DOMAIN_MIN 0.0 0.0 0.0\r
        DOMAIN_MAX 1.0 1.0 1.0\r
        \r
        0 0 0\r
        1 0 0\r
        0 1 0\r
        1 1 0\r
        0 0 1\r
        1 0 1\r
        0 1 1\r
        1 1 1\r
        """

        let lut = try CubeLUT(cubeFileText: text)

        XCTAssertEqual(lut.dimension, 2)
        // Second entry is pure red: red changes fastest
        XCTAssertEqual(Array(floats(lut.data)[4..<8]), [1, 0, 0, 1])
    }

    func testParserRejectsBrokenFiles() {
        let cases: [(String, CubeLUT.ParsingError)] = [
            ("0 0 0\n", .missingSize),
            ("LUT_1D_SIZE 2\n0 0 0\n1 1 1\n", .unsupported(keyword: "LUT_1D_SIZE")),
            ("LUT_3D_SIZE 128\n", .unsupportedSize(128)),
            ("LUT_3D_SIZE 2\nDOMAIN_MAX 2 2 2\n", .unsupported(keyword: "DOMAIN_MAX")),
            ("LUT_3D_SIZE 2\n0 0 0\n", .wrongValueCount(expected: 8, actual: 1)),
            ("LUT_3D_SIZE 2\n0 0\n", .invalidLine(2))
        ]

        for (text, expectedError) in cases {
            XCTAssertThrowsError(try CubeLUT(cubeFileText: text), text) { error in
                XCTAssertEqual(error as? CubeLUT.ParsingError, expectedError)
            }
        }
    }

    // MARK: - Neutral look

    /// The cube filter must return what plain trilinear interpolation of the
    /// table gives, i.e. Core Image adds no color conversion around the cube.
    /// Rendered the way the pipeline does it: extended linear BT.2020 working
    /// space, half float, no conversion on the way in and out
    func testLUTFilterMatchesTrilinearReference() throws {
        let workingSpace = try XCTUnwrap(CGColorSpace(name: CGColorSpace.extendedLinearITUR_2020))
        let context = CIContext(options: [
            .workingColorSpace: workingSpace,
            .workingFormat: NSNumber(value: CIFormat.RGBAh.rawValue)
        ])

        let lut = CubeLUT.neutral()
        let colors = bt709Grid(steps: 16)
        let input = colors.map { color -> SIMD4<Float> in
            let working = ColorMath.bt709ToBT2020 * color
            return SIMD4(working.x, working.y, working.z, 1)
        }

        let width = 256
        let rowBytes = width * MemoryLayout<SIMD4<Float>>.stride
        let source = CIImage(bitmapData: input.withUnsafeBufferPointer { Data(buffer: $0) },
                             bytesPerRow: rowBytes,
                             size: CGSize(width: width, height: input.count / width),
                             format: .RGBAf,
                             colorSpace: nil)

        let graded = lut.apply(to: PipelineKernels.appleLogCodes(source), colorSpace: workingSpace)
        var output = [SIMD4<Float>](repeating: .zero, count: input.count)

        output.withUnsafeMutableBytes { buffer in
            guard let baseAddress = buffer.baseAddress else { return }

            context.render(graded,
                           toBitmap: baseAddress,
                           rowBytes: rowBytes,
                           bounds: graded.extent,
                           format: .RGBAf,
                           colorSpace: nil)
        }

        var maxError: Float = 0

        for (color, pixel) in zip(colors, output) {
            let expected = trilinear(lut, at: appleLogCodes(for: color))
            maxError = max(maxError, simd_reduce_max(simd_abs(SIMD3(pixel.x, pixel.y, pixel.z) - expected)))
        }

        XCTAssertLessThan(maxError, 1.5 / 255)
    }

    /// The table itself against the direct math, at its nodes. Between the
    /// nodes a cube is an approximation by construction. Measured against
    /// the direct transform (x/255): grays up to 5.3 for 33 points and 1.9
    /// for 64, pure black 4.8 and 4.0, the BT.709 gamut edge 40 and 31
    func testNeutralLUTNodes() {
        let knee: Float = 0.8
        let lut = CubeLUT.neutral(highlightKnee: knee)
        let table = floats(lut.data)
        let size = lut.dimension

        // Gray axis: the gamut matrix keeps neutrals, so only the curves act
        for node in 0..<size {
            let linear = ColorMath.appleLogDecode(Float(node) / Float(size - 1))
            let expected = ColorMath.linearToSRGB(ColorMath.highlightRollOff(linear, knee: knee))
            let index = (node + node * size + node * size * size) * 4

            for channel in 0..<3 {
                XCTAssertEqual(table[index + channel], expected, accuracy: 1e-3, "node \(node)")
            }
        }

        // Red changes fastest: the last entry of the first row is the
        // brightest BT.2020 red, which lands outside BT.709 as pure red
        let redCorner = (size - 1) * 4
        XCTAssertEqual(table[redCorner], 1, accuracy: 1e-3)
        XCTAssertEqual(table[redCorner + 1], 0)
        XCTAssertEqual(table[redCorner + 2], 0)
    }

}

// MARK: - Helpers
private extension CubeLUTTests {

    func floats(_ data: Data) -> [Float] {
        return data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
    }

    /// Linear BT.709 colors covering the whole gamut, edges included
    func bt709Grid(steps: Int) -> [SIMD3<Float>] {
        var colors = [SIMD3<Float>]()

        for blue in 0..<steps {
            for green in 0..<steps {
                for red in 0..<steps {
                    colors.append(SIMD3(Float(red), Float(green), Float(blue)) / Float(steps - 1))
                }
            }
        }

        return colors
    }

    /// What the pipeline feeds the look with for a linear BT.709 color
    func appleLogCodes(for linear709: SIMD3<Float>) -> SIMD3<Float> {
        let working = ColorMath.bt709ToBT2020 * linear709

        return SIMD3(ColorMath.appleLogEncode(working.x),
                     ColorMath.appleLogEncode(working.y),
                     ColorMath.appleLogEncode(working.z))
    }

    /// CPU reference of the cube lookup
    func trilinear(_ lut: CubeLUT, at codes: SIMD3<Float>) -> SIMD3<Float> {
        let table = floats(lut.data)
        let size = lut.dimension
        let position = simd_clamp(codes, SIMD3(repeating: 0), SIMD3(repeating: 1)) * Float(size - 1)
        let base = simd_min(position.rounded(.down), SIMD3(repeating: Float(size - 2)))
        let fraction = position - base
        var result = SIMD3<Float>(repeating: 0)

        for corner in 0..<8 {
            let offset = SIMD3<Float>(Float(corner & 1), Float((corner >> 1) & 1), Float((corner >> 2) & 1))
            let weights = offset * fraction + (1 - offset) * (1 - fraction)
            let node = base + offset
            let index = (Int(node.x) + Int(node.y) * size + Int(node.z) * size * size) * 4

            result += weights.x * weights.y * weights.z * SIMD3(table[index], table[index + 1], table[index + 2])
        }

        return result
    }

}
