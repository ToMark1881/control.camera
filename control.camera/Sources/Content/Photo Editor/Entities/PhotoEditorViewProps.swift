//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorViewProps.swift
//  control.camera
//

import CoreGraphics

struct PhotoEditorViewProps {
    /// The kind of the file: HEIC, RAW, Live Photo
    let title: String
    /// Where the photo comes from
    let subtitle: String
    /// The strip over the photo
    let settings: [ShootSettingViewProps]
    /// nil while the preset can not be changed
    let presetWheel: PresetWheelViewProps?
    /// Width to height of the frame, nil when the photo is not being cropped
    let cropAspectRatio: CGFloat?
    let isOriginalEnabled: Bool
    let hint: PhotoEditorHintViewProps
    /// The photo is shown without the edit
    let isComparing: Bool
    let isUndoEnabled: Bool
    let isRedoEnabled: Bool
    let isSaveEnabled: Bool
    /// Nothing can be changed until the photo is saved
    let isSaving: Bool
    let isCloseEnabled: Bool
}
