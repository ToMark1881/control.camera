//
//  HintView.swift
//  control.camera
//

import EZLayout
import UIKit

/// A short text over a photo
final class HintView: UIView {

    private enum Constants {
        static let insets = UIEdgeInsets(top: 5.0, left: 11.0, bottom: 5.0, right: 11.0)
        static let cornerRadius: CGFloat = 10.0
        static let fontSize: CGFloat = 12.0
        static let backgroundAlpha: CGFloat = 0.65
    }

    // MARK: - UI Elements

    private let label = UILabel()

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setup(text: String, isHighlighted: Bool) {
        label.text = text
        label.textColor = isHighlighted ? .black : .white
        backgroundColor = isHighlighted
            ? UIColor.Control.yellow
            : UIColor.black.withAlphaComponent(Constants.backgroundAlpha)
    }

}

private extension HintView {

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        isUserInteractionEnabled = false
        cornerRadius = Constants.cornerRadius
        label.font = .touchSans(weight: .regular, size: Constants.fontSize)
        label.textAlignment = .center
        label.numberOfLines = 0
    }

    func setupSubviews() {
        addSubview(label)
    }

    func setupLayout() {
        label.ezl.edgesToSuperview(insets: Constants.insets)
    }

}
