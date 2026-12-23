//
//  PreviewLumaMap.swift
//  control.camera
//

import CoreGraphics
import Metal

/// How bright the camera frame is on the screen: a coarse grid of average
/// lumas over it. The values are display codes (0...1), the first row is the top one
struct PreviewLumaMap {

    static let columns = 24
    static let rows = 32

    private enum Constants {
        /// The brightest gray with a 4.5:1 contrast to white text.
        /// Lower makes the backing darker
        static let readableLuma: CGFloat = 0.46
        /// The part of a control that decides how bright it is. An average
        /// would miss a control that is only half on a bright object
        static let brightestShare: CGFloat = 0.25
    }

    let values: [CGFloat]

    init(values: [CGFloat]) {
        self.values = values
    }

    /// - Parameter texture: RGBA codes, one pixel for one cell of the grid
    init(texture: MTLTexture) {
        let rowBytes = Self.columns * 4
        var bytes = [UInt8](repeating: 0, count: rowBytes * Self.rows)

        texture.getBytes(&bytes,
                         bytesPerRow: rowBytes,
                         from: MTLRegionMake2D(0, 0, Self.columns, Self.rows),
                         mipmapLevel: 0)

        values = stride(from: 0, to: bytes.count, by: 4).map { index in
            let red = CGFloat(bytes[index])
            let green = CGFloat(bytes[index + 1])
            let blue = CGFloat(bytes[index + 2])

            return (0.2126 * red + 0.7152 * green + 0.0722 * blue) / 255.0
        }
    }

    /// The opacity of black that makes white text readable in this part of the frame
    /// - Parameter unitRect: in fractions of the camera frame. Black screen is around the frame
    func backingAlpha(in unitRect: CGRect) -> CGFloat {
        let luma = brightestLuma(in: unitRect)

        return luma > Constants.readableLuma ? 1.0 - Constants.readableLuma / luma : 0.0
    }

    private func brightestLuma(in unitRect: CGRect) -> CGFloat {
        let gridRect = CGRect(x: unitRect.minX * CGFloat(Self.columns),
                              y: unitRect.minY * CGFloat(Self.rows),
                              width: unitRect.width * CGFloat(Self.columns),
                              height: unitRect.height * CGFloat(Self.rows)).integral

        let lumas = (Int(gridRect.minY)..<Int(gridRect.maxY)).flatMap { row in
            (Int(gridRect.minX)..<Int(gridRect.maxX)).map { column in
                (0..<Self.rows).contains(row) && (0..<Self.columns).contains(column)
                    ? values[row * Self.columns + column]
                    : 0.0
            }
        }

        guard !lumas.isEmpty else { return 0.0 }

        let count = max(Int(CGFloat(lumas.count) * Constants.brightestShare), 1)

        return lumas.sorted(by: >).prefix(count).reduce(0.0, +) / CGFloat(count)
    }

}
