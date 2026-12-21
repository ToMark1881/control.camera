//  VIPER Template created by Vladyslav Vdovychenko
//  
//  MainCameraViewInput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

protocol MainCameraViewInputProtocol: BaseViewControllerProtocol {
    func setup(with sections: [CollectionSectionModel])
    func setupDock(with sections: [CollectionSectionModel])

    func setCaptureAnimation(active: Bool)
    func setArrangeMode(active: Bool)
    func setupPresetWheel(with props: PresetWheelViewProps)
}
