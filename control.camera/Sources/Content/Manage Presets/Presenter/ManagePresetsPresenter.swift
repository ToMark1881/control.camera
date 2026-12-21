//  VIPER Template created by Vladyslav Vdovychenko
//
//  ManagePresetsPresenter.swift
//  control.camera
//

import CoreGraphics
import Foundation

final class ManagePresetsPresenter: BasePresenter {

    weak var view: ManagePresetsViewInput!
    var router: ManagePresetsRouterInput!
    
    var presetsStorage: PresetsStorage!
    var presetMapper: PresetMapper!

    weak var moduleOutput: ManagePresetsModuleOutput?
    
}

// MARK: - View - Presenter
extension ManagePresetsPresenter: ManagePresetsViewOutput {

    func onViewDidLoad() {
        reloadUI()
    }

    func didRenamePreset(at index: Int, to name: String) {
        guard let preset = presetsStorage.presets[safe: index] else { return }

        let trimmedName = String(name.trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(max(PresetConstants.maxNameLength, preset.name.count)))

        // Names identify presets in the select control, so empty and
        // duplicated names are rejected, as well as the reserved "Off"
        guard !trimmedName.isEmpty,
              trimmedName != PresetConstants.virtualOffPresetName,
              trimmedName == preset.name || presetsStorage.preset(named: trimmedName) == nil else {
            reloadUI()
            return
        }

        guard trimmedName != preset.name else { return }

        presetsStorage.renamePreset(id: preset.id, name: trimmedName)
        moduleOutput?.didUpdatePresets()
        reloadUI()
    }

    func didDeletePreset(at index: Int) {
        guard let preset = presetsStorage.presets[safe: index] else { return }

        presetsStorage.deletePreset(id: preset.id)
        moduleOutput?.didUpdatePresets()
        reloadUI()
    }

}

// MARK: - Router - Presenter
extension ManagePresetsPresenter: ManagePresetsRouterOutput {

}

private extension ManagePresetsPresenter {

    func reloadUI() {
        let viewModels = presetsStorage.presets.enumerated().map { index, preset in
            let parameters = parameters(for: preset)

            return PresetCellViewModel(name: preset.name,
                                       settingsCountText: settingsCountText(for: parameters.count),
                                       parameters: parameters,
                                       baseSettingsText: "Base settings, nothing changed",
                                       maxNameLength: PresetConstants.maxNameLength,
                                       onRename: { [weak self] name in
                                           self?.didRenamePreset(at: index, to: name)
                                       })
        }

        let properties = ManagePresetsViewProperties(sections: [TableSectionModel(with: viewModels)],
                                                     subtitle: subtitle(for: viewModels.count),
                                                     isEmptyStateVisible: viewModels.isEmpty)
        view.update(with: properties)
    }

    func parameters(for preset: CameraPreset) -> [PresetParameterViewModel] {
        return presetMapper.presetableControlTypes.compactMap { type -> PresetParameterViewModel? in
            guard let value = preset.values[type.rawValue] else {
                return nil
            }

            return PresetParameterViewModel(title: type.title,
                                            value: presetMapper.displayValue(for: value),
                                            swatchColor: swatchColor(for: type, value: value))
        }
    }

    func swatchColor(for type: ControlType, value: PresetValue) -> CGColor? {
        guard type == .borderColor, case .string(let colorName) = value else {
            return nil
        }

        return BorderColorCameraControl.BorderColor(rawValue: colorName)?.cgColor
    }

    func settingsCountText(for count: Int) -> String? {
        switch count {
        case 0:
            return nil
        case 1:
            return "1 setting"
        default:
            return "\(count) settings"
        }
    }

    func subtitle(for presetsCount: Int) -> String {
        switch presetsCount {
        case 0:
            return "No saved looks"
        case 1:
            return "1 saved look"
        default:
            return "\(presetsCount) saved looks"
        }
    }

}
