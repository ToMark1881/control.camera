//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorViewOutput.swift
//  control.camera
//

import CoreGraphics

protocol PhotoEditorViewOutput: AnyObject {
    func onViewDidLoad()
    /// The place for the photo has got another size, in pixels
    func onPhotoResize(to pixelSize: CGSize)
    func onSettingTap(_ type: ControlType)
    /// The photo is being held to see the original
    func onCompareChange(_ isComparing: Bool)
    /// The user has started or finished turning a control
    func onAdjustingChange(_ isAdjusting: Bool)
    /// - Parameter translation: how far the photo has moved, 1 is the side of the frame
    func onCropChange(translation: CGPoint, scale: CGFloat)
    func onCropChangeEnd()
    func onCropResetButtonTap()
    func onCropDoneButtonTap()
    /// Row 0 is "Off"
    func didSelectPreset(at index: Int)
    func didEndPresetSelection()
    func didTapControl(at index: Int)
    func didMoveControl(from sourceIndex: Int, to destinationIndex: Int)
    func didDropControlToTrash(at index: Int)
    func onOriginalButtonTap()
    func onUndoButtonTap()
    func onRedoButtonTap()
    func onSaveButtonTap()
    func onCloseButtonTap()
}
