//
//  CameraViewConfiguration.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

protocol CameraViewConfiguration where Self: BaseViewControllerProtocol {
    
    var cameraContainerView: CameraContainerView { get set }
    var cameraContainerAspectRatioConstraint: NSLayoutConstraint! { get set }
    
    func setupCameraLayer(_ layer: CALayer)
    func showControlContainer(_ isActive: Bool)
    func setCameraLayer(hidden: Bool)
    /// Darkens the place under the controls that lie on a bright part of the frame
    func updateControlsBacking(with lumaMap: PreviewLumaMap)
}
