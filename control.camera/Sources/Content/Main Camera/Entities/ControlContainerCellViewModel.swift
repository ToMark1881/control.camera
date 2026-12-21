//
//  ControlContainerCellViewModel.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 17.03.2024.
//

import UIKit

class ControlContainerCellViewModel: BaseCollectionCellViewModel<ControlContainerCollectionViewCell> {
    
    var embeddedView: UIView
    private let inset: CGFloat
    
    init(embeddedView: UIView, inset: CGFloat = 5) {
        self.embeddedView = embeddedView
        self.inset = inset
    }
    
    override func setup(on cell: CellType) {
        super.setup(on: cell)
        
        cell.contentView.backgroundColor = .clear
        cell.contentView.addSubview(embeddedView)
        embeddedView.pinViewToEdgesOfSuperview(leftOffset: inset,
                                               rightOffset: inset,
                                               topOffset: inset,
                                               bottomOffset: inset)
    }
    
}
