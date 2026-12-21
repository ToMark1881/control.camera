//
//  MainCameraPresenter+Analytics.swift
//  control.camera
//

import Foundation

extension MainCameraPresenter {

    func addPhotoToShootSummary() {
        let lens = settingsStorage.deviceControl?.selectedDevice.map({ "\($0.type)" })

        shootSummary.add(.init(preset: presetAnalyticsName,
                               format: settingsStorage.formatControl.photoFormat.rawValue,
                               lens: lens ?? "unknown",
                               trigger: captureTrigger,
                               controls: controlsSetByUser))
    }

    /// Visits without photos are not sent: they are the sessions of the SDK
    /// that have no such event
    func trackShootSummary() {
        guard shootSummary.photosCount > 0 else { return }

        analyticsService.track(.shootFinished, parameters: shootSummary.parameters)
        analyticsService.flush()
        shootSummary = ShootSummary()
    }

}

private extension MainCameraPresenter {

    /// Never the name the user gave to a preset
    var presetAnalyticsName: String {
        guard let preset = presetsStorage.selectedPreset else {
            return "off"
        }

        if presetsStorage.presets.contains(where: { $0.id == preset.id }) {
            return "own"
        }

        return settingsStorage.film?.rawValue ?? "locked"
    }

    var controlsSetByUser: Set<ControlType> {
        let presetValues = presetsStorage.selectedPreset?.values ?? [:]
        let changedValues = presetMapper.snapshot(from: settingsStorage)
            .filter({ presetValues[$0.key] != $0.value })
        var controls = Set(changedValues.keys.compactMap({ ControlType(rawValue: $0) }))

        if settingsStorage.flashControl?.flashMode == .on {
            controls.insert(.flash)
        }

        if let zoom = settingsStorage.zoomControl?.controlValue, let selected = zoom.selected, selected != zoom.min {
            controls.insert(.zoom)
        }

        if case .locked? = settingsStorage.focusControl?.focusType {
            controls.insert(.focus)
        }

        if case .locked? = settingsStorage.exposureControl?.exposureType {
            controls.insert(.exposure)
        }

        if case .locked? = settingsStorage.isoControl?.isoType {
            controls.insert(.iso)
        }

        return controls
    }

}
