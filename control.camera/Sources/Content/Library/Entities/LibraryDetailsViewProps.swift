//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryDetailsViewProps.swift
//  control.camera
//

import Foundation

struct LibraryDetailsViewProps {
    let isShotWithControl: Bool
    /// The preset of a photo shot with the app, the camera of any other
    let source: String?
    /// nil until the file is read
    let details: String?
    /// What VoiceOver reads
    let description: String
}
