//
//  FormatCameraControl.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 17.04.2024.
//

import Foundation
import AVFoundation

typealias PhotoFormatType = FormatCameraControl.PhotoFormat

class FormatCameraControl: CameraControl {
    
    enum PhotoFormat: String {
        case jpeg = "JPEG"
        case heic = "HEIC"
        case raw = "RAW"
        case proRaw = "ProRAW"

        var isRAW: Bool {
            return self == .raw || self == .proRaw
        }

        /// ProRAW is offered only with the new pipeline, which develops it
        static var available: [PhotoFormat] {
            return FeatureFlags.isNewPipelineEnabled ? [.jpeg, .heic, .raw, .proRaw] : [.jpeg, .heic, .raw]
        }
    }
    
    var controlType: ControlType {
        return .format
    }
    
    var elementHeight: CGFloat? {
        return 100.0
    }
    
    var valueType: CameraControlValueType! = .array(ArrayControlValue(array: PhotoFormat.available.map({ $0.rawValue }),
                                                                      selected: nil))
    
    var photoFormat: PhotoFormat {
        guard let value = controlValue.selected else {
            return .jpeg
        }
        
        let selectedAspectRatio = PhotoFormat(rawValue: value) ?? .jpeg
        
        return selectedAspectRatio
    }
}

private extension FormatCameraControl {
    
    var controlValue: ArrayControlValue {
        guard case let .array(value) = valueType else {
            fatalError("Wrong CameraControlValueType")
        }
        
        return value
    }
    
}
