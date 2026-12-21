//
//  ShutterButtonCollectionViewCell.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 17.03.2024.
//

import EZLayout
import UIKit

protocol ShutterButtonCellOutput: AnyObject {
    func onShutterButtonTap()
}

class ShutterButtonCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var shutterButton: ShutterButton!
    
    weak var output: ShutterButtonCellOutput?

    /// Replaces the shutter while the controls are arranged:
    /// a control dropped here is removed from the grid
    private lazy var trashImageView: UIImageView = {
        let configuration = UIImage.SymbolConfiguration(pointSize: 34, weight: .light)
        let imageView = UIImageView(image: UIImage(systemName: "trash", withConfiguration: configuration))
        imageView.tintColor = .white
        imageView.isHidden = true
        imageView.isAccessibilityElement = true
        imageView.accessibilityLabel = "Remove from Board"

        contentView.addSubview(imageView)
        imageView.ezl.centerXToSuperview()
        imageView.ezl.centerYToSuperview()

        return imageView
    }()

    func setTrashMode(active: Bool) {
        shutterButton.isHidden = active
        trashImageView.isHidden = !active
    }

    func setTrashHighlighted(_ isHighlighted: Bool) {
        UIView.animate(withDuration: 0.15) {
            self.trashImageView.tintColor = isHighlighted ? .systemRed : .white
            self.trashImageView.transform = isHighlighted ? CGAffineTransform(scaleX: 1.3, y: 1.3) : .identity
        }
    }
    
    @IBAction func didTapOnShutterButton(_ sender: Any) {
        // output?.onShutterButtonTap()
    }
    
    @IBAction func didTouchShutterButton(_ sender: Any) {
        output?.onShutterButtonTap()
    }
}
