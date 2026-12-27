//
//  MainCameraPresenter+ShootSettings.swift
//  control.camera
//

import UIKit

// MARK: - Last photo
extension MainCameraPresenter: LastPhotoServiceOutput {

    func didUpdateLastPhoto(_ image: UIImage?) {
        view.setLastPhoto(image)
    }

}

// MARK: - Shoot page settings strip
extension MainCameraPresenter {

    /// The fixed order of the strip: what matters most while shooting
    /// goes first, the look dials follow, the border closes the list
    private static let shootSettingsOrder: [ControlType] = [
        .device, .zoom, .focus, .exposure, .iso, .exposureValue, .whiteBalance, .whiteBalancePreset,
        .flash, .form, .format,
        .look, .contrast, .gamma, .shoulder, .lift, .highlights, .shadows, .chrome, .blackWhite,
        .red, .green, .blue,
        .noise, .grainSize, .bloom, .bloomLevel, .halation,
        .frame, .borderColor
    ]

    /// The strip shows the same values as the control modules do
    func reloadShootSettings() {
        var props: [ShootSettingViewProps] = MainCameraPresenter.shootSettingsOrder.compactMap { type in
            guard let control = storedControl(for: type),
                  let (value, isDefault) = control.valueDescription,
                  !value.isEmpty else {
                return nil
            }

            // The focus set on the frame is not a value of the control
            if type == .focus, let frameFocusTitle = frameFocusTitle {
                return ShootSettingViewProps(type: type, title: control.title, value: frameFocusTitle, isDefault: false)
            }

            // A control left in auto shows what the camera chooses for it
            if isDefault, let liveTitle = liveValueTitles[type] {
                return ShootSettingViewProps(type: type, title: control.title, value: liveTitle, isDefault: true)
            }

            return ShootSettingViewProps(type: type, title: control.title, value: value, isDefault: isDefault)
        }

        // The way to the paid plans while nothing is locked
        if let daysLeft = proSubscriptionService.trialDaysLeft {
            props.insert(ShootSettingViewProps(type: nil,
                                               title: "PRO",
                                               value: LS.Camera.trialDaysLeft(days: daysLeft),
                                               isDefault: false,
                                               isHighlighted: true),
                         at: 0)
        }

        view.setupShootSettings(with: props)
    }

    /// Opens the page with the control of the tapped setting. A control
    /// that is not on the grid is offered for the first empty slot
    func openControl(of type: ControlType) {
        let arrangement = arrangeService.controlArrangement

        if let index = arrangement.firstIndex(of: type) {
            view.showControl(at: index)
            return
        }

        guard let emptyIndex = arrangement.firstIndex(of: .empty) else {
            // What to do with a full grid is not decided yet
            Logger.shared.log("No empty slot for \(type.title)", type: .all)
            return
        }

        view.showControl(at: emptyIndex)
        router.presentControlsList(moduleInput: &controlsListModuleInput, moduleOutput: self)
        controlsListModuleInput?.setup(with: type, at: emptyIndex)
    }

    // MARK: - Live values

    /// Rounds the camera values to the steps of their controls, so the
    /// texts change only when the next step is reached
    func updateLiveValueTitles(with values: CameraLiveValues) {
        var titles = [ControlType: String]()

        if let isoControl = settingsStorage.isoControl,
           let iso = isoControl.allISOArray.min(by: { abs($0 - values.iso) < abs($1 - values.iso) }) {
            titles[.iso] = Int(iso).description
        }

        if let exposureControl = settingsStorage.exposureControl, values.exposureDuration > 0 {
            let speed = 1.0 / values.exposureDuration
            let nearest = exposureControl.exposureArray.min(by: {
                abs(log(Double($0) / speed)) < abs(log(Double($1) / speed))
            })

            titles[.exposure] = nearest.map({ "1/\($0)" })
        }

        if settingsStorage.whiteBalanceControl != nil {
            let step = LiveValueConstants.temperatureStep
            titles[.whiteBalance] = Int((values.whiteBalanceTemperature / step).rounded() * step).description
        }

        guard titles != liveValueTitles else {
            return
        }

        liveValueTitles = titles
        applyLiveValueTitles()
        reloadShootSettings()
    }

    /// The control modules show the live value in place of "Auto"
    func applyLiveValueTitles() {
        let prefix = LiveValueConstants.autoPrefix

        if let title = liveValueTitles[.iso] {
            isoModuleInput?.updateDefaultValue(prefix + title)
        }

        if let title = liveValueTitles[.exposure] {
            exposureModuleInput?.updateDefaultValue(prefix + title)
        }

        if let title = liveValueTitles[.whiteBalance] {
            whiteBalanceModuleInput?.updateDefaultValue(prefix + title)
        }
    }

    // MARK: - Focus on the frame

    /// Focuses and exposes for the point of the frame. It wins over the
    /// lens position set with the focus control
    func focusFrame(at point: CGPoint, isLocked: Bool) {
        if let focusControl = settingsStorage.focusControl, case .locked = focusControl.focusType {
            let autoControl = FocusCameraControl(min: camera.settings.minLensPosition,
                                                 max: camera.settings.maxLensPosition,
                                                 focus: .auto)
            settingsStorage.store(autoControl)
            focusModuleInput?.updateSwitch(for: autoControl)
        }

        camera.focus(atLayerPoint: point, isLocked: isLocked)

        frameFocusState = isLocked ? .locked : .point
        view.setFocusIndicator(at: point, isLocked: isLocked)
        reloadShootSettings()
    }

    func resetFrameFocus() {
        guard frameFocusState != .none else {
            return
        }

        frameFocusState = .none
        view.setFocusIndicator(at: nil, isLocked: false)
        reloadShootSettings()
    }

}

private extension MainCameraPresenter {

    enum LiveValueConstants {
        /// Marks a value the camera has chosen by itself in a control module
        static let autoPrefix = "A "
        static let temperatureStep: Float = 100.0
    }

    var frameFocusTitle: String? {
        switch frameFocusState {
        case .none:
            return nil
        case .point:
            return LS.Value.focusTap
        case .locked:
            return LS.Value.focusLocked
        }
    }

    func storedControl(for type: ControlType) -> CameraControl? {
        switch type {
        case .flash:
            return settingsStorage.flashControl
        case .form:
            return settingsStorage.formControl
        case .device:
            return settingsStorage.deviceControl
        case .zoom:
            return settingsStorage.zoomControl
        case .focus:
            return settingsStorage.focusControl
        case .exposure:
            return settingsStorage.exposureControl
        case .iso:
            return settingsStorage.isoControl
        case .whiteBalance:
            return settingsStorage.whiteBalanceControl
        case .whiteBalancePreset:
            return settingsStorage.whiteBalancePresetControl
        case .format:
            return settingsStorage.formatControl
        case .frame:
            return settingsStorage.frameControl
        case .borderColor:
            return settingsStorage.borderColorControl
        case .noise:
            return settingsStorage.noiseControl
        case .contrast:
            return settingsStorage.contrastControl
        case .red:
            return settingsStorage.redControl
        case .green:
            return settingsStorage.greenControl
        case .blue:
            return settingsStorage.blueControl
        case .blackWhite:
            return settingsStorage.blackWhiteControl
        default:
            return settingsStorage.recipeControls[type]
        }
    }

}
