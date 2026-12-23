//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackViewOutput.swift
//  control.camera
//

import Foundation

protocol FeedbackViewOutput: AnyObject {
    func onViewDidLoad()
    func onYesTap()
    func onNoTap()
    func onReasonTap(at index: Int)
    func onSendTap()
    func onCloseTap()
    /// The sheet was swiped down
    func onDismissed()
}
