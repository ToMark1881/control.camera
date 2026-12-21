//
//  Recipe.swift
//  control.camera
//

import Foundation

/// Parameters of the photo pipeline, shared by the preview and the photo.
/// The ranges and the defaults are assumptions (the reference spec does
/// not state them) and are meant to be tuned
struct Recipe: Codable, Equatable {

    static let neutral = Recipe()

    /// Stops, -2...2
    var exposure: Float = 0
    /// Midtone power, 0.5...2
    var gamma: Float = 1
    /// Highlight recovery, 0...1
    var shoulder: Float = 0
    /// Shadow lift, 0.5...2. Above 1 lifts shadows and midtones
    var lift: Float = 1

    /// S-curve, -1...1. Added to both `highlights` and `shadows`
    var contrast: Float = 0
    /// -1...1, positive brightens the highlights
    var highlights: Float = 0
    /// -1...1, positive deepens the shadows
    var shadows: Float = 0
    /// Darkening of saturated colors, 0...1
    var chrome: Float = 0

    /// nil skips the look stage
    var look: PipelineLook?
    /// 0...1
    var lookStrength: Float = 1

    /// Linear level where the glow starts, 0...1
    var bloomThreshold: Float = 0.8
    /// 0...1
    var bloomAmount: Float = 0
    /// 0...1
    var halationAmount: Float = 0

    /// 0...1
    var grainAmount: Float = 0
    /// Grain cell scale, 1...4. 1 is one pixel at the reference resolution
    var grainSize: Float = 1

    /// The white balance locked on the camera at capture, nil for auto.
    /// The camera applies it itself; it is kept so a RAW photo can be
    /// developed again with the same dials
    var whiteBalance: WhiteBalance?

    struct WhiteBalance: Codable, Equatable {
        /// Kelvin
        var temperature: Float
        /// Green (-150) ... magenta (+150), nil keeps the camera's own tint
        var tint: Float?
    }

}

/// The app's own generated looks
enum PipelineLook: String, Codable, CaseIterable {
    case neutral

    var lut: CubeLUT {
        switch self {
        case .neutral:
            return PipelineLook.neutralLUT
        }
    }

    private static let neutralLUT = CubeLUT.neutral()
}
