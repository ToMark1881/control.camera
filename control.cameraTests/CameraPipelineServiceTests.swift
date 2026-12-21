//
//  CameraPipelineServiceTests.swift
//  control.cameraTests
//

import XCTest
import CoreImage
import simd
@testable import control_camera

final class CameraPipelineServiceTests: XCTestCase {

    private enum Scene {
        /// A white square in the middle of a black frame
        static let side = 64
        static let square = 28..<36
        static let center = 32 * side + 32
        /// Two pixels outside the square edge
        static let nearSquare = 32 * side + 38
        static let corner = 0
    }

    /// The reference side equals the test frame, so the radii are in pixels
    private let service = CameraPipelineServiceImplementation(config: PipelineConfig(referenceShortSide: 64,
                                                                                     bloomRadius: 4,
                                                                                     halationRadius: 6))

    // MARK: - Whole graph

    func testNeutralRecipeKeepsDisplayCodes() {
        let input = (0..<1024).map { index -> TestPixel in
            let t = Float(index) / 1023
            return TestPixel(t, t * t, 1 - t, 1)
        }

        let source = PipelineSource.displayReferred(TestImage.make(input, width: 1024), transfer: .sRGB)
        let output = TestImage.render(service.makeImage(from: source, recipe: .neutral), with: service.context)

        XCTAssertLessThan(TestImage.maxDifference(output, input), 1.0 / 255)
    }

    func testNeutralLookKeepsMidGray() {
        // 18% gray as an sRGB code
        let gray = ColorMath.linearToSRGB(0.18)
        let input = [TestPixel](repeating: TestPixel(gray, gray, gray, 1), count: 16)
        let source = PipelineSource.displayReferred(TestImage.make(input, width: 4), transfer: .sRGB)

        var recipe = Recipe.neutral
        recipe.look = .neutral

        let output = TestImage.render(service.makeImage(from: source, recipe: recipe), with: service.context)

        XCTAssertLessThan(TestImage.maxDifference(output, input), 2.0 / 255)
    }

    func testLookStrengthZeroSkipsTheLook() {
        let input = [TestPixel(0.9, 0.1, 0.4, 1), TestPixel(0.02, 0.5, 0.98, 1)]
        let source = PipelineSource.displayReferred(TestImage.make(input, width: 2), transfer: .sRGB)

        var recipe = Recipe.neutral
        recipe.look = .neutral
        recipe.lookStrength = 0

        let withLook = TestImage.render(service.makeImage(from: source, recipe: recipe), with: service.context)
        let withoutLook = TestImage.render(service.makeImage(from: source, recipe: .neutral), with: service.context)

        XCTAssertEqual(withLook, withoutLook)
    }

    // MARK: - Bloom and halation

    func testHalationIsRedRingAroundHighlight() {
        var recipe = Recipe.neutral
        recipe.bloomThreshold = 0.5
        recipe.halationAmount = 1

        let output = TestImage.render(service.applyGlowAndGrain(to: whiteSquare(), recipe: recipe),
                                      with: service.context)
        let ring = output[Scene.nearSquare]

        // Light spills outside the highlight with the halation tint
        XCTAssertGreaterThan(ring.x, 0.01)
        XCTAssertEqual(ring.y / ring.x, 0.16, accuracy: 0.01)
        XCTAssertEqual(ring.z / ring.x, 0.025, accuracy: 0.01)

        // The highlight itself and the far pixels stay as they were
        XCTAssertEqual(output[Scene.center].x, 1, accuracy: 1e-3)
        XCTAssertEqual(output[Scene.center].y, 1, accuracy: 1e-3)
        XCTAssertEqual(output[Scene.corner].x, 0, accuracy: 1e-3)
    }

    func testBloomIsNeutralGlowOverHighlight() {
        var recipe = Recipe.neutral
        recipe.bloomThreshold = 0.5
        recipe.bloomAmount = 1

        let output = TestImage.render(service.applyGlowAndGrain(to: whiteSquare(), recipe: recipe),
                                      with: service.context)
        let glow = output[Scene.nearSquare]

        XCTAssertGreaterThan(glow.x, 0.01)
        XCTAssertEqual(glow.y, glow.x, accuracy: 1e-3)
        XCTAssertEqual(glow.z, glow.x, accuracy: 1e-3)

        // Unlike halation, the glow also lies on top of its source
        XCTAssertGreaterThan(output[Scene.center].x, 1.1)
        XCTAssertEqual(output[Scene.corner].x, 0, accuracy: 1e-3)
    }

    func testGrainCellFollowsResolution() {
        // Twice the reference side: one grain cell covers 2 x 2 pixels
        let side = 128
        let gray = [TestPixel](repeating: TestPixel(0.5, 0.5, 0.5, 1), count: side * side)

        var recipe = Recipe.neutral
        recipe.grainAmount = 1

        let output = TestImage.render(service.applyGlowAndGrain(to: TestImage.make(gray, width: side), recipe: recipe),
                                      with: service.context)

        var distinctCells = Set<Float>()

        for y in stride(from: 0, to: side, by: 2) {
            for x in stride(from: 0, to: side, by: 2) {
                let cell = [output[y * side + x], output[y * side + x + 1],
                            output[(y + 1) * side + x], output[(y + 1) * side + x + 1]]

                XCTAssertTrue(cell.allSatisfy { $0 == cell[0] }, "cell \(x), \(y)")
                distinctCells.insert(cell[0].x)
            }
        }

        XCTAssertGreaterThan(distinctCells.count, 1000)
    }

}

private extension CameraPipelineServiceTests {

    func whiteSquare() -> CIImage {
        var pixels = [TestPixel](repeating: TestPixel(0, 0, 0, 1), count: Scene.side * Scene.side)

        for y in Scene.square {
            for x in Scene.square {
                pixels[y * Scene.side + x] = TestPixel(1, 1, 1, 1)
            }
        }

        return TestImage.make(pixels, width: Scene.side)
    }

}
