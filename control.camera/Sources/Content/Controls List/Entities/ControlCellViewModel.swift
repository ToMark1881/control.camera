//
//  ControlCellViewModel.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import UIKit

class ControlCellViewModel: BaseTableCellViewModel<ControlTableViewCell> {
    
    let isSelected: Bool
    let isLocked: Bool
    let type: ControlType

    enum Constants {
        static let radioButtonOnImage = UIImage(named: "Radio Button On")!
        static let radioButtonOffImage = UIImage(named: "Radio Button Off")!
        static let lockedSuffix = "  PRO"
    }

    init(isSelected: Bool, isLocked: Bool = false, type: ControlType) {
        self.isSelected = isSelected
        self.isLocked = isLocked
        self.type = type
    }

    override func setup(on cell: CellType) {
        super.setup(on: cell)

        cell.radioButtonImageView.image = isSelected ? Constants.radioButtonOnImage : Constants.radioButtonOffImage
        cell.nameLabel.text = isLocked ? type.title + Constants.lockedSuffix : type.title
    }
    
}
