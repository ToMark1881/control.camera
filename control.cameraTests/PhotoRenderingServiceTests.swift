//
//  PhotoRenderingServiceTests.swift
//  control.cameraTests
//

import CoreImage
import ImageIO
import simd
import UniformTypeIdentifiers
import XCTest
@testable import control_camera

final class PhotoRenderingServiceTests: XCTestCase {

    private let pipelineService: CameraPipelineServiceImplementation = {
        let service = CameraPipelineServiceImplementation()
        service.croppingService = CroppingServiceImplementation()
        service.colorCorrectionApplyingService = ColorCorrectionApplyingServiceImplementation()
        service.frameApplyingService = FrameApplyingServiceImplementation()

        return service
    }()

    private lazy var service: PhotoRenderingService = {
        let service = PhotoRenderingServiceImplementation()
        service.pipelineService = pipelineService

        return service
    }()

    // MARK: - Colors

    /// The same color in two profiles must give the same sRGB codes
    func testProfileOfThePhotoIsRespected() throws {
        let color = try XCTUnwrap(CGColor(srgbRed: 0.8, green: 0.4, blue: 0.2, alpha: 1))

        for profile in [CGColorSpace.sRGB, CGColorSpace.displayP3, CGColorSpace.adobeRGB1998] {
            for type in [UTType.jpeg, .heic, .png] {
                let photo = try makePhoto(profile: profile, type: type, colors: [color])

                for maxSide in [nil, 32] as [CGFloat?] {
                    let codes = try centerCodes(of: PhotoSource(data: photo, maxSide: maxSide))
                    let difference = simd_reduce_max(simd_abs(codes - TestPixel(0.8, 0.4, 0.2, 1)))

                    XCTAssertLessThan(difference, 3.0 / 255, "\(profile) \(type) \(String(describing: maxSide))")
                }
            }
        }
    }

    // MARK: - File

    func testFileTypeAndProfile() throws {
        let color = try XCTUnwrap(CGColor(srgbRed: 0.8, green: 0.4, blue: 0.2, alpha: 1))
        let raw = TestDNG.make(level: 0.2)
        let cases: [(source: Data, type: UTType?, expected: UTType)] = [
            (try makePhoto(profile: CGColorSpace.displayP3, type: .jpeg, colors: [color]), nil, .jpeg),
            (try makePhoto(profile: CGColorSpace.displayP3, type: .heic, colors: [color]), nil, .heic),
            (try makePhoto(profile: CGColorSpace.displayP3, type: .png, colors: [color]), nil, .jpeg),
            (raw, nil, .jpeg),
            (raw, .heic, .heic)
        ]

        for (source, type, expected) in cases {
            let file = try service.makeFile(from: PhotoSource(data: source),
                                            development: PhotoDevelopment(),
                                            settings: PipelineSettings(),
                                            type: type)
            let imageSource = try XCTUnwrap(CGImageSourceCreateWithData(file as CFData, nil))
            let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(imageSource, 0, nil))

            XCTAssertEqual(CGImageSourceGetType(imageSource) as String?, expected.identifier)
            XCTAssertEqual(image.colorSpace?.name, CGColorSpace.sRGB)
        }
    }

    func testBrokenFileIsReported() {
        XCTAssertThrowsError(try PhotoSource(data: Data("not a photo".utf8)))
    }

    // MARK: - Exposure

    /// The scene is brighter than display white. RAW still holds that light,
    /// while the pipeline would only make the white gray
    func testRAWExposureBringsTheHighlightsBack() throws {
        let raw = TestDNG.make(level: 0.6, baselineExposure: 2)
        var darkerPipeline = PipelineSettings()
        darkerPipeline.recipe.exposure = -2

        let developed = try centerCodes(of: PhotoSource(data: raw), development: PhotoDevelopment(exposure: -2))
        let pipeline = try centerCodes(of: PhotoSource(data: raw), settings: darkerPipeline)

        XCTAssertLessThan(developed.y, 0.99)
        XCTAssertGreaterThan(developed.y, pipeline.y + 0.2)
    }

    func testExposureOfAProcessedPhotoGoesToThePipeline() throws {
        let color = try XCTUnwrap(CGColor(srgbRed: 0.8, green: 0.4, blue: 0.2, alpha: 1))
        let source = try PhotoSource(data: makePhoto(profile: CGColorSpace.sRGB, type: .png, colors: [color]))
        var settings = PipelineSettings()
        settings.recipe.exposure = -1

        XCTAssertEqual(try centerCodes(of: source, development: PhotoDevelopment(exposure: -1)),
                       try centerCodes(of: source, settings: settings))
    }

    // MARK: - White balance

    /// A higher temperature is warmer and a positive tint is more magenta,
    /// for RAW and for a processed photo
    func testWhiteBalanceDirection() throws {
        let gray = try XCTUnwrap(CGColor(srgbRed: 0.5, green: 0.5, blue: 0.5, alpha: 1))
        let photos = [TestDNG.make(level: 0.2),
                      try makePhoto(profile: CGColorSpace.sRGB, type: .png, colors: [gray])]

        for photo in photos {
            let source = try PhotoSource(data: photo)
            let asShot = try centerCodes(of: source)
            let warm = try centerCodes(of: source, development: development(temperature: 9_000))
            let cold = try centerCodes(of: source, development: development(temperature: 3_200))
            let magenta = try centerCodes(of: source, development: development(temperature: 5_200, tint: 60))
            let plain = try centerCodes(of: source, development: development(temperature: 5_200, tint: 0))

            XCTAssertEqual(asShot.x, asShot.z, accuracy: 0.01)
            XCTAssertGreaterThan(warm.x, warm.z + 0.05)
            XCTAssertGreaterThan(cold.z, cold.x + 0.05)
            XCTAssertLessThan(magenta.y, plain.y - 0.02)

            // One source serves the whole editing session
            XCTAssertEqual(try centerCodes(of: source), asShot)
        }
    }

    // MARK: - Crop

    func testCropRectCountsFromTheTopLeftCorner() throws {
        let red = try XCTUnwrap(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        let blue = try XCTUnwrap(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
        let source = try PhotoSource(data: makePhoto(profile: CGColorSpace.sRGB, type: .png, colors: [red, blue]))

        var settings = PipelineSettings()
        settings.cropRect = CGRect(x: 0.25, y: 0, width: 0.5, height: 0.25)

        let top = try service.makeImage(from: source, development: PhotoDevelopment(), settings: settings)
        XCTAssertEqual(top.extent.size, CGSize(width: 32, height: 24))
        XCTAssertGreaterThan(try centerCodes(of: source, settings: settings).x, 0.9)

        settings.cropRect = CGRect(x: 0.25, y: 0.75, width: 0.5, height: 0.25)
        XCTAssertGreaterThan(try centerCodes(of: source, settings: settings).z, 0.9)

        // The original form: the camera would have cut this photo to 3:4
        settings.cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
        XCTAssertEqual(try service.makeImage(from: source, development: PhotoDevelopment(), settings: settings).extent.size,
                       CGSize(width: 64, height: 96))
        XCTAssertFalse(settings.isNeutral)
    }

    func testCenterCropOfAnyShape() {
        let service = CroppingServiceImplementation()

        for ratio in [3.0 / 4, 4.0 / 3, 9.0 / 16, 16.0 / 9, 1] as [CGFloat] {
            for size in [CGSize(width: 300, height: 400), CGSize(width: 400, height: 300)] {
                let rect = service.crop(size: size, for: ratio)

                XCTAssertEqual(rect.width / rect.height, ratio, accuracy: 1e-6)
                XCTAssertTrue(CGRect(origin: .zero, size: size).insetBy(dx: -1e-6, dy: -1e-6).contains(rect))
                XCTAssertTrue(abs(rect.width - size.width) < 1e-6 || abs(rect.height - size.height) < 1e-6)
            }
        }
    }

    // MARK: - Screen

    func testScreenCopyMatchesTheFile() throws {
        var settings = PipelineSettings()
        settings.recipe.look = .golden200
        settings.recipe.contrast = 0.3
        let edit = PhotoDevelopment(exposure: -0.4, whiteBalance: .init(temperature: 4_000, tint: 10))

        for photo in [TestDNG.make(level: 0.3),
                      try makePhoto(profile: CGColorSpace.displayP3,
                                    type: .heic,
                                    colors: [XCTUnwrap(CGColor(srgbRed: 0.8, green: 0.4, blue: 0.2, alpha: 1))])] {
            let screen = try PhotoSource(data: photo, maxSide: 48)
            let image = try service.makeImage(from: screen, development: edit, settings: settings)
            let difference = try centerCodes(of: screen, development: edit, settings: settings)
                - centerCodes(of: PhotoSource(data: photo), development: edit, settings: settings)

            XCTAssertLessThanOrEqual(max(image.extent.width, image.extent.height), 48)
            XCTAssertLessThan(simd_reduce_max(simd_abs(difference)), 3.0 / 255)
        }
    }

}

private extension PhotoRenderingServiceTests {

    func development(temperature: Float, tint: Float? = nil) -> PhotoDevelopment {
        return PhotoDevelopment(whiteBalance: .init(temperature: temperature, tint: tint))
    }

    func centerCodes(of source: PhotoSource,
                     development: PhotoDevelopment = PhotoDevelopment(),
                     settings: PipelineSettings = PipelineSettings()) throws -> TestPixel {
        let image = try service.makeImage(from: source, development: development, settings: settings)
        let center = CGRect(x: image.extent.midX.rounded(.down), y: image.extent.midY.rounded(.down), width: 1, height: 1)

        return try XCTUnwrap(TestImage.render(image.cropped(to: center), with: pipelineService.context).first)
    }

    /// 64 x 96, horizontal stripes of the colors from the top
    func makePhoto(profile: CFString, type: UTType, colors: [CGColor]) throws -> Data {
        let size = CGSize(width: 64, height: 96)
        let context = try XCTUnwrap(CGContext(data: nil,
                                              width: Int(size.width),
                                              height: Int(size.height),
                                              bitsPerComponent: 8,
                                              bytesPerRow: 0,
                                              space: XCTUnwrap(CGColorSpace(name: profile)),
                                              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let height = size.height / CGFloat(colors.count)

        for (index, color) in colors.enumerated() {
            context.setFillColor(color)
            context.fill(CGRect(x: 0, y: size.height - CGFloat(index + 1) * height, width: size.width, height: height))
        }

        let data = NSMutableData()
        let file = try XCTUnwrap(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(file,
                                   try XCTUnwrap(context.makeImage()),
                                   [kCGImageDestinationLossyCompressionQuality: 1] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(file))

        return data as Data
    }

}
