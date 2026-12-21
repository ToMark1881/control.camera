//
//  CubeLUT.swift
//  control.camera
//

import Foundation
import CoreImage
import simd

/// A 3D look-up table of the pipeline look stage.
/// Contract (zerocam-pipeline-spec.md, stage 3): the input is Apple Log
/// codes in BT.2020 / D65, the output is display-referred sRGB codes
struct CubeLUT {

    enum ParsingError: Error, Equatable {
        case missingSize
        case unsupportedSize(Int)
        case unsupported(keyword: String)
        case invalidLine(Int)
        case wrongValueCount(expected: Int, actual: Int)
    }

    /// Core Image does not accept cubes larger than 64
    static let supportedDimensions = 2...64

    let dimension: Int

    /// RGBA float32 entries, red changes fastest: the order of both
    /// the .cube format and CIColorCube
    let data: Data

    /// Applies the LUT to Apple Log codes. `colorSpace` must be the working
    /// space of the rendering context, so Core Image adds no conversion of
    /// its own and the cube reads and writes the codes untouched
    func apply(to image: CIImage, colorSpace: CGColorSpace) -> CIImage {
        // ponytail: the filter is rebuilt per call; cache one CIFilter per
        // look if the cube upload shows up in the preview frame time
        return image.applyingFilter("CIColorCubeWithColorSpace", parameters: [
            "inputCubeDimension": dimension,
            "inputCubeData": data,
            "inputColorSpace": colorSpace
        ])
    }

}

// MARK: - .cube files
extension CubeLUT {

    init(contentsOf url: URL) throws {
        try self.init(cubeFileText: String(contentsOf: url, encoding: .utf8))
    }

    /// Parses the text of a 3D .cube file with the default 0...1 domain
    init(cubeFileText text: String) throws {
        var size: Int?
        var values = [Float]()

        for (index, rawLine) in text.split(whereSeparator: \.isNewline).enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            guard let first = line.first, first != "#" else {
                continue
            }

            let fields = line.split(whereSeparator: \.isWhitespace)

            if first.isLetter {
                switch fields[0] {
                case "TITLE":
                    break
                case "LUT_3D_SIZE":
                    guard fields.count == 2, let parsedSize = Int(fields[1]) else {
                        throw ParsingError.invalidLine(index + 1)
                    }

                    guard CubeLUT.supportedDimensions.contains(parsedSize) else {
                        throw ParsingError.unsupportedSize(parsedSize)
                    }

                    size = parsedSize
                    values.reserveCapacity(parsedSize * parsedSize * parsedSize * 4)
                case "DOMAIN_MIN", "DOMAIN_MAX", "LUT_3D_INPUT_RANGE":
                    // Only the default 0...1 input domain is supported
                    let defaults: [Substring: [Float]] = ["DOMAIN_MIN": [0, 0, 0],
                                                          "DOMAIN_MAX": [1, 1, 1],
                                                          "LUT_3D_INPUT_RANGE": [0, 1]]

                    guard fields.dropFirst().compactMap({ Float($0) }) == defaults[fields[0]] else {
                        throw ParsingError.unsupported(keyword: String(fields[0]))
                    }
                default:
                    throw ParsingError.unsupported(keyword: String(fields[0]))
                }

                continue
            }

            let rgb = fields.compactMap { Float($0) }

            guard fields.count == 3, rgb.count == 3, rgb.allSatisfy(\.isFinite) else {
                throw ParsingError.invalidLine(index + 1)
            }

            values.append(contentsOf: rgb)
            values.append(1)
        }

        guard let size = size else {
            throw ParsingError.missingSize
        }

        let expectedCount = size * size * size

        guard values.count == expectedCount * 4 else {
            throw ParsingError.wrongValueCount(expected: expectedCount, actual: values.count / 4)
        }

        self.init(dimension: size, data: values.withUnsafeBufferPointer { Data(buffer: $0) })
    }

    func cubeFileText(title: String) -> String {
        var lines = ["TITLE \"\(title)\"", "LUT_3D_SIZE \(dimension)"]

        data.withUnsafeBytes { buffer in
            let values = buffer.bindMemory(to: Float.self)

            for entry in stride(from: 0, to: values.count, by: 4) {
                lines.append(String(format: "%.6f %.6f %.6f", values[entry], values[entry + 1], values[entry + 2]))
            }
        }

        return lines.joined(separator: "\n") + "\n"
    }

}

// MARK: - Generated looks
extension CubeLUT {

    /// The app's own neutral look: Apple Log -> linear BT.2020 -> BT.709
    /// primaries -> highlight roll-off -> sRGB codes.
    ///
    /// A cube cannot follow the hard clips of this transform inside a cell,
    /// so pure black and the gamut edge come out a few codes off the direct
    /// math (see CubeLUTTests); the roll-off keeps the white end smooth.
    /// - Parameter highlightKnee: linear level where the roll-off towards
    ///   white starts (assumption, to be tuned on a device). 1 only clips
    static func neutral(dimension: Int = 64, highlightKnee: Float = 0.8) -> CubeLUT {
        let lastIndex = Float(dimension - 1)
        var values = [Float]()
        values.reserveCapacity(dimension * dimension * dimension * 4)

        for blue in 0..<dimension {
            for green in 0..<dimension {
                for red in 0..<dimension {
                    let codes = SIMD3(Float(red), Float(green), Float(blue)) / lastIndex
                    let linear2020 = SIMD3(ColorMath.appleLogDecode(codes.x),
                                           ColorMath.appleLogDecode(codes.y),
                                           ColorMath.appleLogDecode(codes.z))
                    let linear709 = ColorMath.bt2020ToBT709 * linear2020

                    for channel in 0..<3 {
                        let toned = ColorMath.highlightRollOff(linear709[channel], knee: highlightKnee)
                        values.append(ColorMath.linearToSRGB(toned))
                    }

                    values.append(1)
                }
            }
        }

        return CubeLUT(dimension: dimension, data: values.withUnsafeBufferPointer { Data(buffer: $0) })
    }

}
