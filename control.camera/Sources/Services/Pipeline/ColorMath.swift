//
//  ColorMath.swift
//  control.camera
//

import Foundation
import simd

/// CPU reference of the pipeline color math (float32), the same constants
/// as in PipelineKernels.ci.metal. Used to generate LUTs and to check
/// the kernels in the unit tests
enum ColorMath {

    // MARK: - Matrices (rows multiply an RGB column vector)

    static let bt709ToBT2020 = simd_float3x3(rows: [
        SIMD3(0.6274039, 0.329283, 0.04331307),
        SIMD3(0.06909729, 0.9195404, 0.01136232),
        SIMD3(0.01639144, 0.08801331, 0.8955953)
    ])

    static let bt2020ToBT709 = simd_float3x3(rows: [
        SIMD3(1.6605, -0.5876, -0.0728),
        SIMD3(-0.1246, 1.1329, -0.0084),
        SIMD3(-0.0182, -0.1006, 1.1187)
    ])

    static let bt2020LumaCoefficients = SIMD3<Float>(0.2627, 0.678, 0.0593)

    // MARK: - sRGB

    static func srgbToLinear(_ code: Float) -> Float {
        return code <= 0.04045 ? code / 12.92 : powf((code + 0.055) / 1.055, 2.4)
    }

    static func linearToSRGB(_ linear: Float) -> Float {
        let l = max(linear, 0)
        return l <= 0.0031308 ? 12.92 * l : 1.055 * powf(l, 1 / 2.4) - 0.055
    }

    // MARK: - Tone

    /// Identity below the knee, then an exponential approach to 1.0 that
    /// keeps the slope continuous at the knee. A knee of 1 or more clips
    static func highlightRollOff(_ linear: Float, knee: Float) -> Float {
        guard knee < 1, linear > knee else {
            return min(linear, 1)
        }

        let range = 1 - knee
        return knee + range * (1 - expf(-(linear - knee) / range))
    }

    // MARK: - Apple Log

    private enum AppleLog {
        static let r0: Float = -0.05641088
        static let rt: Float = 0.01
        static let c: Float = 47.28711
        static let beta: Float = 0.00964052
        static let gamma: Float = 0.08550479
        static let delta: Float = 0.6933695
        static let pt: Float = c * (rt - r0) * (rt - r0)
    }

    static func appleLogEncode(_ linear: Float) -> Float {
        let code: Float

        if linear < AppleLog.rt {
            let toe = max(linear - AppleLog.r0, 0)
            code = AppleLog.c * toe * toe
        } else {
            code = AppleLog.gamma * log2f(max(linear + AppleLog.beta, 1e-6)) + AppleLog.delta
        }

        return min(max(code, 0), 1)
    }

    static func appleLogDecode(_ code: Float) -> Float {
        let p = min(max(code, 0), 1)

        return p < AppleLog.pt
            ? (p / AppleLog.c).squareRoot() + AppleLog.r0
            : exp2f((p - AppleLog.delta) / AppleLog.gamma) - AppleLog.beta
    }

}
