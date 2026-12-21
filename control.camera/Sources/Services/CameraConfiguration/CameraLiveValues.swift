//
//  CameraLiveValues.swift
//  control.camera
//

import Foundation

/// What the camera currently uses, whether set by the user or chosen by itself
struct CameraLiveValues: Equatable {
    let iso: Float
    /// Seconds
    let exposureDuration: Double
    /// Kelvin
    let whiteBalanceTemperature: Float
}
