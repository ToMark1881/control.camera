//
//  PresetCellViewModel.swift
//  control.camera
//

import UIKit

struct PresetParameterViewModel {
    let title: String
    let value: String
    /// Set for values that are colors, shown as a dot next to the value
    let swatchColor: CGColor?
}

class PresetCellViewModel: BaseTableCellViewModel<PresetTableViewCell> {

    let name: String
    let settingsCountText: String?
    let parameters: [PresetParameterViewModel]
    let baseSettingsText: String
    let maxNameLength: Int
    let onRename: ((String) -> Void)

    init(name: String,
         settingsCountText: String?,
         parameters: [PresetParameterViewModel],
         baseSettingsText: String,
         maxNameLength: Int,
         onRename: @escaping ((String) -> Void)) {
        self.name = name
        self.settingsCountText = settingsCountText
        self.parameters = parameters
        self.baseSettingsText = baseSettingsText
        self.maxNameLength = maxNameLength
        self.onRename = onRename
    }

    override func setup(on cell: CellType) {
        super.setup(on: cell)

        cell.setup(with: self)
    }

}
