//
//  PreviewLumaMapTests.swift
//  control.cameraTests
//

import CoreImage
import QuartzCore
import XCTest
@testable import control_camera

final class PreviewLumaMapTests: XCTestCase {

    // MARK: - Backing

    func testNoBackingOnADarkFrame() {
        XCTAssertEqual(solidMap(0.0).backingAlpha(in: Self.tile), 0.0)
        XCTAssertEqual(solidMap(0.45).backingAlpha(in: Self.tile), 0.0)
    }

    func testWhiteTextIsReadableOnAnyFrame() {
        for step in 0...20 {
            let luma = CGFloat(step) / 20.0
            let backed = luma * (1.0 - solidMap(luma).backingAlpha(in: Self.tile))
            let linear = backed <= 0.04045 ? backed / 12.92 : pow((backed + 0.055) / 1.055, 2.4)

            XCTAssertGreaterThanOrEqual(1.05 / (linear + 0.05), 4.5, "luma \(luma)")
        }
    }

    func testHalfBrightControlIsBackedAsABrightOne() {
        let map = map { column, _ in column < PreviewLumaMap.columns / 2 ? 1.0 : 0.0 }

        XCTAssertEqual(map.backingAlpha(in: CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.25)),
                       solidMap(1.0).backingAlpha(in: Self.tile),
                       accuracy: 0.001)
        XCTAssertEqual(map.backingAlpha(in: CGRect(x: 0.5, y: 0.25, width: 0.5, height: 0.25)), 0.0)
    }

    func testScreenAroundTheFrameIsBlack() {
        XCTAssertEqual(solidMap(1.0).backingAlpha(in: CGRect(x: 0.0, y: 1.0, width: 0.3, height: 0.2)), 0.0)
        XCTAssertEqual(solidMap(1.0).backingAlpha(in: CGRect(x: -0.5, y: -0.5, width: 0.3, height: 0.2)), 0.0)
        XCTAssertEqual(solidMap(1.0).backingAlpha(in: .zero), 0.0)
    }

    // MARK: - Sampling

    func testSampledRowsGoFromTheTop() throws {
        let size = CGSize(width: 1206, height: 1608)
        let top = CGRect(x: 0, y: size.height * 0.75, width: size.width, height: size.height * 0.25)
        let map = try sample(CIImage(color: .white).cropped(to: top)
            .composited(over: CIImage(color: .black).cropped(to: CGRect(origin: .zero, size: size))))

        XCTAssertEqual(value(in: map, column: 12, row: 1), 1.0, accuracy: 0.02)
        XCTAssertEqual(value(in: map, column: 12, row: 30), 0.0, accuracy: 0.02)
        XCTAssertEqual(value(in: map, column: 0, row: 0), 1.0, accuracy: 0.05)
    }

    func testFineDetailsAreAveraged() throws {
        let size = CGSize(width: 1206, height: 1608)
        let stripes = CIFilter(name: "CIStripesGenerator", parameters: [
            "inputColor0": CIColor.white, "inputColor1": CIColor.black, "inputWidth": 5.0, "inputSharpness": 1.0
        ])?.outputImage
        let map = try sample(XCTUnwrap(stripes).cropped(to: CGRect(origin: .zero, size: size)))

        for column in 1..<PreviewLumaMap.columns - 1 {
            XCTAssertEqual(value(in: map, column: column, row: 16), 0.5, accuracy: 0.1, "column \(column)")
        }
    }

    func testCodesOfTheFrameAreNotConverted() throws {
        let pixels = [TestPixel](repeating: TestPixel(0.7, 0.7, 0.7, 1.0), count: 240 * 320)
        let map = try sample(TestImage.make(pixels, width: 240))

        XCTAssertEqual(value(in: map, column: 12, row: 16), 0.7, accuracy: 0.01)
    }

}

private extension PreviewLumaMapTests {

    static let tile = CGRect(x: 0.0, y: 0.2, width: 0.3, height: 0.2)

    func map(_ luma: (Int, Int) -> CGFloat) -> PreviewLumaMap {
        return PreviewLumaMap(values: (0..<PreviewLumaMap.rows).flatMap { row in
            (0..<PreviewLumaMap.columns).map({ luma($0, row) })
        })
    }

    func solidMap(_ luma: CGFloat) -> PreviewLumaMap {
        return map({ _, _ in luma })
    }

    func value(in map: PreviewLumaMap, column: Int, row: Int) -> CGFloat {
        return map.values[row * PreviewLumaMap.columns + column]
    }

    /// Draws and samples the image the way the service does it for a video frame.
    /// It has to be a real drawable: Core Image writes other textures upside down
    func sample(_ image: CIImage) throws -> PreviewLumaMap {
        let previewView = PipelinePreviewView(frame: CGRect(origin: .zero, size: image.extent.size))
        (previewView.layer as? CAMetalLayer)?.drawableSize = image.extent.size

        let pipelineService = CameraPipelineServiceImplementation()
        let previewService = PipelinePreviewService()
        previewService.pipelineService = pipelineService

        let sampled = expectation(description: "sampled")
        var map: PreviewLumaMap?

        let isDrawn = previewView.present({ texture, commandBuffer in
            pipelineService.render(image, to: texture, commandBuffer: commandBuffer)
            previewService.sampleLuma(of: texture, commandBuffer: commandBuffer) {
                map = $0
                sampled.fulfill()
            }
        })

        XCTAssertTrue(isDrawn)
        wait(for: [sampled], timeout: 5.0)

        return try XCTUnwrap(map)
    }

}
