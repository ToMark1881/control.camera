//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallViewOutput.swift
//  control.camera
//

import Foundation

protocol PaywallViewOutput: AnyObject {
    func onViewDidLoad()

    func didSelectPlan(at index: Int)
    func onRestoreTap()
    func onCloseTap()
}
