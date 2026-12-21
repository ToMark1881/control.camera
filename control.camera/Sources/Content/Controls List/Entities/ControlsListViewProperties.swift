//
//  ControlsListViewProperties.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 30.03.2024.
//

import Foundation

struct ControlsListViewProperties {
    let sections: [TableSectionModel]
    /// The button is hidden without a title
    let actionButtonTitle: String?
    let actionButtonStyle: ControlCameraButtonStyle = .accentYellow
}
