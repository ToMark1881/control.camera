//  VIPER Template created by Vladyslav Vdovychenko
//
//  SavePhotoViewProps.swift
//  control.camera
//

import Foundation

struct SavePhotoViewProps {
    /// The user picks one of them when there are several
    let copies: [SavePhotoCopyViewProps]
    let replaceText: String
    let isReplaceEnabled: Bool
}
