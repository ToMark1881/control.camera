//
//  FeedbackReason.swift
//  control.camera
//

import Foundation

/// What the user is not satisfied with. The raw values go to the analytics
enum FeedbackReason: String, CaseIterable {
    case photoQuality
    case controls
    case speed
    case missingFeature
    case price
    case other

    var title: String {
        switch self {
        case .photoQuality:
            return LS.Feedback.reasonPhotoQuality
        case .controls:
            return LS.Feedback.reasonControls
        case .speed:
            return LS.Feedback.reasonSpeed
        case .missingFeature:
            return LS.Feedback.reasonMissingFeature
        case .price:
            return LS.Feedback.reasonPrice
        case .other:
            return LS.Feedback.reasonOther
        }
    }
}
