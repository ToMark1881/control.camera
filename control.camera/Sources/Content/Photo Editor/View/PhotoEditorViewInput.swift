//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorViewInput.swift
//  control.camera
//

import UIKit

protocol PhotoEditorViewInput: BaseViewControllerProtocol {
    func setup(with props: PhotoEditorViewProps)
    func setupControls(with sections: [CollectionSectionModel])
    func setupDock(with sections: [CollectionSectionModel])
    /// The control that stays in the dock while the photo is being cropped
    func setupCropControl(_ controlView: UIView)
    func setArrangeMode(active: Bool)
    func expandPresetWheel()
    /// Stands in for the photo until it is drawn, nil removes it
    func setPlaceholder(_ image: UIImage?)
    func setOriginalThumbnail(_ image: UIImage?)
    /// Opens the page of the control and highlights it
    func showControl(at index: Int)
}
