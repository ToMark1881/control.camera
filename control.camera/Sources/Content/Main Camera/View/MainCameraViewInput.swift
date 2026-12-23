//  VIPER Template created by Vladyslav Vdovychenko
//  
//  MainCameraViewInput.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

protocol MainCameraViewInputProtocol: BaseViewControllerProtocol {
    /// nil when the last photo is not on the screen
    var libraryOrigin: LibraryOrigin? { get }

    func setup(with sections: [CollectionSectionModel])
    func setupDock(with sections: [CollectionSectionModel])

    func setCaptureAnimation(active: Bool)
    func setArrangeMode(active: Bool)
    func setupPresetWheel(with props: PresetWheelViewProps)
    func setupShootSettings(with props: [ShootSettingViewProps])
    /// Scrolls to the page of the grid slot and highlights the slot
    func showControl(at index: Int)
    /// - Parameter point: in the coordinates of the camera frame, nil hides the indicator
    func setFocusIndicator(at point: CGPoint?, isLocked: Bool)
    /// The newest photo takes the place of the arrange control on the Shoot page
    func setLastPhoto(_ image: UIImage?)
    func showMessage(_ text: String)
}
