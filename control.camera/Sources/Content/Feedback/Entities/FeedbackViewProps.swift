//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackViewProps.swift
//  control.camera
//

import Foundation

struct FeedbackViewProps {
    let title: String
    let subtitle: String
    /// nil while the user is asked whether they are satisfied
    let reasons: [FeedbackReasonViewProps]?
    let isSendEnabled: Bool
}
