//  VIPER Template created by Vladyslav Vdovychenko
//  
//  MainCameraViewOutput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

protocol MainCameraViewOutputProtocol: AnyObject {
    func onViewDidLoad()
    func onViewWillAppear()
    func onViewWillDisappear()
    func onViewDidAppear()
    func onViewDidDisappear()
    func onApplicationDidEnterBackground()
    func didSetupCameraLayer()
    func didTapControl(at index: Int)
    func didMoveControl(from sourceIndex: Int, to destinationIndex: Int)
    func didDropControlToTrash(at index: Int)
    /// Called while the preset wheel is still moving
    func didSelectPreset(at index: Int)
    func didEndPresetSelection()
    func didTapShootSetting(_ type: ControlType)
    func didTapTrial()
    /// - Parameter point: in the coordinates of the camera frame
    func didTapFrame(at point: CGPoint)
    func didHoldFrame(at point: CGPoint)
    func didTapLastPhoto()
}
