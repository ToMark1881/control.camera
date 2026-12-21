//
//  PaywallBadgeView.swift
//  control.camera
//

import EZLayout
import UIKit

final class PaywallBadgeView: UIView {

    enum Style {
        case tinted
        case filled
    }

    // MARK: - UI Elements

    private let titleLabel = UILabel()

    // MARK: - Lifecycle

    init(text: String, style: Style, fontSize: CGFloat) {
        super.init(frame: .zero)

        setupAppearance(text: text, style: style, fontSize: fontSize)
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

}

// MARK: - Private
private extension PaywallBadgeView {

    enum Constants {
        static let cornerRadius: CGFloat = 4.0
        static let tintedBackgroundAlpha: CGFloat = 0.25
        static let titleInsets: UIEdgeInsets = .horizontal(5.0) + .vertical(2.0)
    }

    func setupAppearance(text: String, style: Style, fontSize: CGFloat) {
        isUserInteractionEnabled = false
        cornerRadius = Constants.cornerRadius

        titleLabel.text = text
        titleLabel.font = .touchSans(weight: .bold, size: fontSize)

        switch style {
        case .tinted:
            backgroundColor = UIColor.Control.yellow.withAlphaComponent(Constants.tintedBackgroundAlpha)
            titleLabel.textColor = UIColor.Control.yellow
        case .filled:
            backgroundColor = UIColor.Control.yellow
            titleLabel.textColor = .black
        }
    }

    func setupSubviews() {
        addSubview(titleLabel)
    }

    func setupLayout() {
        titleLabel.ezl.edgesToSuperview(insets: Constants.titleInsets)
    }

}
