//
//  ShootSettingViewProps.swift
//  control.camera
//

import Foundation

/// One setting of the Shoot page strip
struct ShootSettingViewProps: Equatable {
    /// nil for the trial of PRO: it is not a setting, but it has its place in the strip
    let type: ControlType?
    let title: String
    let value: String
    /// Auto and base values are shown dimmed
    let isDefault: Bool
    /// The values changed by the editor are yellow
    var isHighlighted = false
}
