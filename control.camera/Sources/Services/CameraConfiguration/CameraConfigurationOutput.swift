//
//  CameraConfigurationOutput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import Foundation

protocol CameraConfigurationOutput: AnyObject {
    func didChangeInputDevice()
    func didChangePhotoFormat()
    /// The camera dropped the point the user focused on
    func didLoseFocusPoint()
    /// Reported a few times a second at most, on the main thread
    func didChangeLiveValues(_ values: CameraLiveValues)
    
    func didSetAutoISO()
    func didSetAutoExposure()
    
    func willCapture()
    func didCapture()
}
