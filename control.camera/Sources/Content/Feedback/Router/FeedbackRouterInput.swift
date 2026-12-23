//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackRouterInput.swift
//  control.camera
//

import Foundation

protocol FeedbackRouterInput: AnyObject {
    /// iOS decides whether its rating window appears, and does not tell it
    func dismissAndRequestReview()
    func dismiss(completion: (() -> Void)?)
}
