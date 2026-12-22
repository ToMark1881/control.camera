//
//  TapticEngineGenerator.swift
//  TemplateApplication
//
//  Created by Vladyslav Vdovychenko on 02.04.2022.
//

import Foundation
import UIKit

enum TapticEngineFeedbackStyle {
    
    case light
    
    case medium
    
    case heavy
}

enum TapticEngineFeedbackType {
    
    case success

    case warning

    case error
    
}

class TapticEngineGenerator {

    /// The softest tap of the system that can still be felt. To be tuned on a device
    private static let tickIntensity: CGFloat = 0.4
    private static let tickGenerator = UIImpactFeedbackGenerator(style: .soft)

    /// Wakes the engine up, so the first tick is not late
    class func prepareTick() {
        tickGenerator.prepare()
    }

    /// One line of a control scale. Call it on the main thread
    class func generateTick() {
        tickGenerator.impactOccurred(intensity: tickIntensity)
        tickGenerator.prepare()
    }

    class func generateFeedback(_ style: TapticEngineFeedbackStyle) {
        if #available(iOS 10.0, *) {
            var feedbackType = UIImpactFeedbackGenerator.FeedbackStyle.light
            
            switch style {
            case .light: feedbackType = .light
            case .medium: feedbackType = .medium
            case .heavy: feedbackType = .heavy
            }
            DispatchQueue.main.async {
                UIImpactFeedbackGenerator(style: feedbackType).impactOccurred()
            }
        }
    }
    
    class func generateNotification(_ type: TapticEngineFeedbackType) {
        if #available(iOS 10.0, *) {
            var notificationType = UINotificationFeedbackGenerator.FeedbackType.success
            
            switch type {
            case .error: notificationType = .error
            case .success: notificationType = .success
            case .warning: notificationType = .warning
            }
            DispatchQueue.main.async {
                UINotificationFeedbackGenerator().notificationOccurred(notificationType)
            }
        }
    }
    
}
