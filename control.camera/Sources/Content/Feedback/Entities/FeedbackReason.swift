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
            return "Photo quality"
        case .controls:
            return "Controls"
        case .speed:
            return "Speed"
        case .missingFeature:
            return "Missing feature"
        case .price:
            return "Price"
        case .other:
            return "Something else"
        }
    }
}
