//
//  PhotoDetailsTests.swift
//  control.cameraTests
//

import ImageIO
import XCTest
@testable import control_camera

final class PhotoDetailsTests: XCTestCase {

    private func makeDetails(isRAW: Bool = false, exif: [CFString: Any]) -> PhotoDetails {
        var details = PhotoDetails(size: CGSize(width: 4032, height: 3024), isRAW: isRAW)
        details.locale = Locale(identifier: "en_US")
        details.read([kCGImagePropertyExifDictionary: exif,
                      kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFModel: "iPhone 15 Pro"]],
                     type: "public.heic")
        return details
    }

    func testShotDescription() {
        let exif: [CFString: Any] = [kCGImagePropertyExifISOSpeedRatings: [100],
                                     kCGImagePropertyExifExposureTime: 0.004,
                                     kCGImagePropertyExifExposureBiasValue: 0.33,
                                     kCGImagePropertyExifFocalLenIn35mmFilm: 24.0]

        XCTAssertEqual(makeDetails(exif: exif).shotDescription, "\(LS.Value.lensWide) · ISO 100 · 1/250 · +0.3 · HEIC")
        XCTAssertEqual(makeDetails(isRAW: true, exif: exif).shotDescription, "\(LS.Value.lensWide) · ISO 100 · 1/250 · +0.3 · RAW")
        XCTAssertEqual(makeDetails(exif: [:]).shotDescription, "HEIC")
    }

    func testExposure() {
        let text = { self.makeDetails(exif: [kCGImagePropertyExifExposureTime: $0,
                                             kCGImagePropertyExifExposureBiasValue: 0.0]).shotDescription }

        XCTAssertEqual(text(0.0), "HEIC")
        XCTAssertEqual(text(0.25), "1/4 · HEIC")
        XCTAssertEqual(text(0.5), "\(LS.Library.exposureSeconds(seconds: "0.5")) · HEIC")
        XCTAssertEqual(text(2.0), "\(LS.Library.exposureSeconds(seconds: "2")) · HEIC")
    }

    func testLens() {
        let lens = { (length: Double, zoom: Double, model: String) in
            self.makeDetails(exif: [kCGImagePropertyExifFocalLenIn35mmFilm: length,
                                    kCGImagePropertyExifDigitalZoomRatio: zoom,
                                    kCGImagePropertyExifLensModel: model]).lens
        }

        XCTAssertEqual(lens(13, 1, "iPhone 15 Pro back triple camera"), LS.Value.lensUltraWide)
        XCTAssertEqual(lens(48, 2, "iPhone 15 Pro back triple camera"), LS.Value.lensWide)
        XCTAssertEqual(lens(77, 1, "iPhone 15 Pro back triple camera"), LS.Value.lensTele)
        XCTAssertEqual(lens(23, 1, "iPhone 15 Pro front TrueDepth camera"), LS.Value.lensFront)
    }

    func testFileDescription() {
        var details = PhotoDetails(size: CGSize(width: 4032, height: 3024), isRAW: false)
        XCTAssertEqual(details.fileDescription, "4032 × 3024")

        details = makeDetails(exif: [:])
        details.fileSize = 2_100_000
        XCTAssertEqual(details.fileDescription, "HEIC · 4032 × 3024 · 2.1 MB")
        XCTAssertEqual(details.cameraName, "iPhone 15 Pro")
    }

}
