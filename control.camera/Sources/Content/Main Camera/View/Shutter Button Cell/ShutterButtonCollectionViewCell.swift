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
    
    // MARK: - UI Elements
    
    let shutterButton = ShutterButton()
    
    /// Replaces the shutter while the controls are arranged:
    /// a control dropped here is removed from the grid
    private lazy var trashImageView: UIImageView = {
        let configuration = UIImage.SymbolConfiguration(pointSize: Constants.trashPointSize, weight: .light)
        let imageView = UIImageView(image: UIImage(systemName: "trash", withConfiguration: configuration))
        imageView.tintColor = .white
        imageView.isHidden = true
        imageView.isAccessibilityElement = true
        imageView.accessibilityLabel = LS.ControlsList.remove

        return imageView
    }()

    weak var output: ShutterButtonCellOutput?

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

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

}

// MARK: - Private
private extension ShutterButtonCollectionViewCell {

    enum Constants {
        static let shutterButtonSize = CGSize(width: 58.0, height: 58.0)
        static let trashPointSize: CGFloat = 34.0
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        clipsToBounds = true
        isMultipleTouchEnabled = true

        shutterButton.setImage(UIImage(named: "Shutter Image"), for: .normal)
        shutterButton.accessibilityLabel = LS.Camera.takePhoto
        // The photo is taken on the touch itself, not when the finger goes up
        shutterButton.addAction(UIAction { [weak self] _ in self?.output?.onShutterButtonTap() }, for: .touchDown)
    }

    func setupSubviews() {
        contentView.addSubview(shutterButton)
        contentView.addSubview(trashImageView)
    }

    func setupLayout() {
        shutterButton.ezl.centerInSuperview()
        shutterButton.ezl.size(Constants.shutterButtonSize)

        trashImageView.ezl.centerInSuperview()
    }

}
