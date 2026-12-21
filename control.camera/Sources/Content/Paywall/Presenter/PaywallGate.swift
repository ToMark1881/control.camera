//
//  PaywallGate.swift
//  control.camera
//

import Foundation

/// What the user tried to do when the compact paywall sheet was shown
enum PaywallGate {
    case control(ControlType)
    /// nil for a preset of the user's own
    case preset(film: PipelineLook?)
}
