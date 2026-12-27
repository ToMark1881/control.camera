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
    private let service: CameraPipelineServiceImplementation = {
        let service = CameraPipelineServiceImplementation(config: PipelineConfig(referenceShortSide: 64,
                                                                                 bloomRadius: 4,
                                                                                 halationRadius: 6))
        service.croppingService = CroppingServiceImplementation()
        service.colorCorrectionApplyingService = ColorCorrectionApplyingServiceImplementation()
        service.frameApplyingService = FrameApplyingServiceImplementation()

        return service
    }()

    // MARK: - Preview and photo

    /// One frame rendered the way the preview does it (a drawable-like
    /// BGRA texture) and the way the photo does it (an 8-bit bitmap)
    func testPreviewAndPhotoRendersMatch() throws {
        let width = 96
        let height = 128
        var input = [TestPixel]()

        for y in 0..<height {
            for x in 0..<width {
                // No symmetry, so a flipped or mirrored render cannot pass
                let isHighlight = (20..<36).contains(x) && (40..<60).contains(y)
                input.append(isHighlight
                    ? TestPixel(1, 1, 1, 1)
                    : TestPixel(Float(x) / Float(width - 1), Float(y) / Float(height - 1), 0.25, 1))
            }
        }

        var settings = PipelineSettings()
        settings.recipe.exposure = 0.3
        settings.recipe.contrast = 0.4
        settings.recipe.chrome = 0.5
        settings.recipe.look = .neutral
        settings.recipe.lookStrength = 0.7
        settings.recipe.bloomThreshold = 0.6
        settings.recipe.bloomAmount = 0.5
        settings.recipe.halationAmount = 0.5
        settings.recipe.grainAmount = 0.5
        settings.channels = CurveColorCorrection(contrast: 0, red: 0.3, green: 0, blue: -0.2)
        settings.frameRelativeWidth = 5

        let source = PipelineSource.displayReferred(TestImage.make(input, width: width), transfer: .sRGB)
        let framed = service.makeImage(from: source, settings: settings)
        let image = framed.transformed(by: CGAffineTransform(translationX: -framed.extent.minX,
                                                             y: -framed.extent.minY))
        let outputWidth = Int(image.extent.width)
        let outputHeight = Int(image.extent.height)
        let rowBytes = outputWidth * 4

        // Photo
        let photoImage = try XCTUnwrap(service.makeCGImage(from: image))
        let photo = [UInt8](try XCTUnwrap(photoImage.dataProvider?.data) as Data)

        XCTAssertEqual(photoImage.bytesPerRow, rowBytes)
        XCTAssertEqual(photoImage.colorSpace?.name, CGColorSpace.sRGB)

        // Preview
        let device = try XCTUnwrap(MTLCreateSystemDefaultDevice())
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm,
                                                                  width: outputWidth,
                                                                  height: outputHeight,
                                                                  mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead, .shaderWrite]

        let texture = try XCTUnwrap(device.makeTexture(descriptor: descriptor))
        let commandBuffer = try XCTUnwrap(device.makeCommandQueue()?.makeCommandBuffer())

        service.render(image, to: texture, commandBuffer: commandBuffer)
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        var preview = [UInt8](repeating: 0, count: rowBytes * outputHeight)
        texture.getBytes(&preview,
                         bytesPerRow: rowBytes,
                         from: MTLRegionMake2D(0, 0, outputWidth, outputHeight),
                         mipmapLevel: 0)

        var maxDifference = 0
        var photoSum = 0

        for row in 0..<outputHeight {
            // Core Image fills a Metal texture bottom row first; on screen
            // the layer still shows the frame upright (checked in the
            // simulator), so the rows are compared mirrored
            let photoRow = row * rowBytes
            let previewRow = (outputHeight - 1 - row) * rowBytes

            for column in stride(from: 0, to: rowBytes, by: 4) {
                // RGBA against BGRA
                for (photoChannel, previewChannel) in [(0, 2), (1, 1), (2, 0)] {
                    let photoValue = Int(photo[photoRow + column + photoChannel])
                    let previewValue = Int(preview[previewRow + column + previewChannel])

                    maxDifference = max(maxDifference, abs(photoValue - previewValue))
                    photoSum += photoValue
                }
            }
        }

        XCTAssertGreaterThan(photoSum, 0)
        XCTAssertLessThanOrEqual(maxDifference, 2)
    }

    // MARK: - Recipe dials

    func testNeutralDialLevelsGiveNeutralRecipe() throws {
        var recipe = Recipe.neutral

        for type in ControlType.recipeControlTypes {
            let control = try XCTUnwrap(RecipeCameraControl(type: type), type.rawValue)
            recipe.setLevel(Float(control.selectedLevel), for: type)
        }

        XCTAssertEqual(recipe, .neutral)
    }

    func testDialLevelsReachTheRecipe() throws {
        var recipe = Recipe.neutral
        recipe.setLevel(5, for: .exposureValue)
        recipe.setLevel(10, for: .lift)
        recipe.setLevel(7, for: .look)
        recipe.setLevel(3, for: .grainSize)

        XCTAssertEqual(recipe.exposure, 1)
        XCTAssertEqual(recipe.lift, 2)
        XCTAssertEqual(recipe.look, .neutral)
        XCTAssertEqual(recipe.lookStrength, 0.7)
        XCTAssertEqual(recipe.grainSize, 3)
    }

    func testHigherBloomLevelLowersTheThreshold() {
        var recipe = Recipe.neutral

        recipe.setLevel(0, for: .bloomLevel)
        XCTAssertEqual(recipe.bloomThreshold, 1)

        recipe.setLevel(10, for: .bloomLevel)
        XCTAssertEqual(recipe.bloomThreshold, 0)
    }

    // MARK: - Photo file

    /// A lossless source goes through the whole photo path: strict decode,
    /// the graph, the 8-bit render and the file with the source metadata
    func testRenderEditKeepsMetadataAndBakesOrientation() throws {
        // Stored 40 x 30 with EXIF orientation "right": shown as 30 x 40,
        // the stored left half becomes the top
        let top: [UInt8] = [200, 100, 50, 255]
        let bottom: [UInt8] = [20, 60, 120, 255]
        var stored = [UInt8]()

        for _ in 0..<30 {
            for x in 0..<40 {
                stored.append(contentsOf: x < 20 ? top : bottom)
            }
        }

        let sRGB = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let storedImage = try XCTUnwrap(CGImage(width: 40,
                                                height: 30,
                                                bitsPerComponent: 8,
                                                bitsPerPixel: 32,
                                                bytesPerRow: 160,
                                                space: sRGB,
                                                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                                                provider: XCTUnwrap(CGDataProvider(data: Data(stored) as CFData)),
                                                decode: nil,
                                                shouldInterpolate: false,
                                                intent: .defaultIntent))

        let sourceData = NSMutableData()
        let sourceFile = try XCTUnwrap(CGImageDestinationCreateWithData(sourceData, "public.tiff" as CFString, 1, nil))
        CGImageDestinationAddImage(sourceFile, storedImage, [
            kCGImagePropertyOrientation: CGImagePropertyOrientation.right.rawValue,
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifLensModel: "Test Lens"]
        ] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(sourceFile))

        let renderer = PhotoRenderingServiceImplementation()
        renderer.pipelineService = service

        let edited = try renderer.makeFile(from: PhotoSource(data: sourceData as Data),
                                           development: PhotoDevelopment(),
                                           settings: PipelineSettings(),
                                           type: .tiff)

        let editedFile = try XCTUnwrap(CGImageSourceCreateWithData(edited as CFData, nil))
        let properties = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(editedFile, 0, nil) as? [CFString: Any])
        let exif = try XCTUnwrap(properties[kCGImagePropertyExifDictionary] as? [CFString: Any])

        XCTAssertEqual(CGImageSourceGetType(editedFile) as String?, "public.tiff")
        XCTAssertEqual(properties[kCGImagePropertyPixelWidth] as? Int, 30)
        XCTAssertEqual(properties[kCGImagePropertyPixelHeight] as? Int, 40)
        XCTAssertEqual(properties[kCGImagePropertyOrientation] as? UInt32, 1)
        XCTAssertEqual(exif[kCGImagePropertyExifLensModel] as? String, "Test Lens")

        let editedImage = try XCTUnwrap(CGImageSourceCreateImageAtIndex(editedFile, 0, nil))
        var pixels = [UInt8](repeating: 0, count: 30 * 40 * 4)
        let bitmap = try XCTUnwrap(CGContext(data: &pixels,
                                             width: 30,
                                             height: 40,
                                             bitsPerComponent: 8,
                                             bytesPerRow: 120,
                                             space: sRGB,
                                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        bitmap.draw(editedImage, in: CGRect(x: 0, y: 0, width: 30, height: 40))

        for channel in 0..<3 {
            XCTAssertEqual(Int(pixels[channel]), Int(top[channel]), accuracy: 1, "top")
            XCTAssertEqual(Int(pixels[39 * 120 + channel]), Int(bottom[channel]), accuracy: 1, "bottom")
        }
    }

    /// One scene in three formats must look the same, with a film or without.
    /// ProRAW is stored dark and carries a gain map that brings the light back
    func testFormatsOfOneSceneMatch() throws {
        let renderer = PhotoRenderingServiceImplementation()
        renderer.pipelineService = service

        let sRGB = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))

        for level in [0.1, 0.2, 0.5] {
            let raw = TestDNG.make(level: level)
            let proRAW = TestDNG.make(level: level / 5, gain: 5)
            // Stands in for the file the camera processes itself
            let processed = try XCTUnwrap(CIContext().jpegRepresentation(of: XCTUnwrap(CIImage(data: raw)),
                                                                         colorSpace: sRGB))

            for look in [nil, PipelineLook.golden200] {
                var settings = PipelineSettings()
                settings.recipe.look = look

                let expected = try editedLevel(of: processed, settings, renderer)
                let message = "\(level), \(look?.rawValue ?? "no film")"

                XCTAssertEqual(try editedLevel(of: raw, settings, renderer),
                               expected, accuracy: 3, "RAW \(message)")
                XCTAssertEqual(try editedLevel(of: proRAW, settings, renderer),
                               expected, accuracy: 12, "ProRAW \(message)")
            }
        }
    }

    /// The green code in the middle of the edited photo, 0...255
    private func editedLevel(of photo: Data,
                             _ settings: PipelineSettings,
                             _ renderer: PhotoRenderingService) throws -> Int {
        let edited = try renderer.makeFile(from: PhotoSource(data: photo),
                                           development: PhotoDevelopment(),
                                           settings: settings,
                                           type: nil)
        let codes = try XCTUnwrap(CIImage(data: edited, options: [.colorSpace: NSNull()]))
        let pixels = TestImage.render(codes, with: service.context)
        let center = pixels[(Int(codes.extent.height) / 2) * Int(codes.extent.width) + Int(codes.extent.width) / 2]

        return Int((center.y * 255).rounded())
    }

    func testFrameAndBlackWhiteWorkOnCodes() throws {
        let frameColor = try XCTUnwrap(CGColor(colorSpace: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
                                               components: [0.5, 0.25, 0.75, 1]))
        let input = [TestPixel](repeating: TestPixel(0.8, 0.4, 0.2, 1), count: 30 * 40)

        var settings = PipelineSettings()
        settings.isBlackWhiteActive = true
        settings.frameRelativeWidth = 10
        settings.frameColor = frameColor

        let source = PipelineSource.displayReferred(TestImage.make(input, width: 30), transfer: .sRGB)
        let image = service.makeImage(from: source, settings: settings)
        let output = TestImage.render(image, with: service.context)
        let outputWidth = Int(image.extent.width)

        // 3:4 needs no crop, the frame adds 10% of the shorter side around
        XCTAssertEqual(image.extent.size, CGSize(width: 36, height: 46))

        // The frame keeps the exact sRGB codes of its color
        XCTAssertLessThan(simd_reduce_max(simd_abs(output[0] - TestPixel(0.5, 0.25, 0.75, 1))), 1.0 / 255)

        // The photo inside is monochrome
        let inside = output[(output.count / outputWidth / 2) * outputWidth + outputWidth / 2]
        XCTAssertEqual(inside.x, inside.y, accuracy: 1e-3)
        XCTAssertEqual(inside.y, inside.z, accuracy: 1e-3)
        XCTAssertGreaterThan(inside.x, 0.2)
    }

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
