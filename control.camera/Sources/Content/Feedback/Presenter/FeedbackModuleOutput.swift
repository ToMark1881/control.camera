//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackModuleOutput.swift
//  control.camera
//

import Foundation

protocol FeedbackModuleOutput: AnyObject {
    /// The reasons are sent and the sheet is closed
    func didSendFeedback()
}
