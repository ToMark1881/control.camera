//
//  ControlTableViewCell.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import EZLayout
import UIKit

class ControlTableViewCell: UITableViewCell {

    // MARK: - UI Elements

    let radioButtonImageView = UIImageView()
    let nameLabel = UILabel()
    let proBadgeContainer = UIView()
    private let proLabel = UILabel()

    // MARK: - Lifecycle

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

}

// MARK: - Private
private extension ControlTableViewCell {

    enum Constants {
        static let radioButtonSize = CGSize(width: 16.0, height: 16.0)
        static let radioButtonLeadingOffset: CGFloat = 30.0
        static let nameFontSize: CGFloat = 17.0
        static let nameLeadingOffset: CGFloat = 20.0
        static let proBadgeAlpha: CGFloat = 0.5
        static let proBadgeHeight: CGFloat = 16.0
        static let proBadgeCornerRadius: CGFloat = 8.0
        static let proBadgeLeadingOffset: CGFloat = 5.0
        static let proFontSize: CGFloat = 8.0
        static let proInsets = EZEdgeInsets(top: 3.0, left: 4.0, bottom: 3.0, right: 2.0)
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        selectionStyle = .none
        contentView.backgroundColor = .black

        radioButtonImageView.tintColor = .white

        nameLabel.font = .touchSans(weight: .regular, size: Constants.nameFontSize)
        nameLabel.textColor = .white

        proBadgeContainer.backgroundColor = UIColor.Control.darkenedYellow
        proBadgeContainer.alpha = Constants.proBadgeAlpha
        proBadgeContainer.cornerRadius = Constants.proBadgeCornerRadius
        proBadgeContainer.clipsToBounds = true

        proLabel.text = "PRO"
        proLabel.font = .touchSans(weight: .bold, size: Constants.proFontSize)
        proLabel.textColor = .black
        proLabel.textAlignment = .center
    }

    func setupSubviews() {
        contentView.addSubview(radioButtonImageView)
        contentView.addSubview(nameLabel)
        contentView.addSubview(proBadgeContainer)
        proBadgeContainer.addSubview(proLabel)
    }

    func setupLayout() {
        radioButtonImageView.ezl.leadingToSuperview(offset: Constants.radioButtonLeadingOffset)
        radioButtonImageView.ezl.centerYToSuperview()
        radioButtonImageView.ezl.size(Constants.radioButtonSize)

        nameLabel.ezl.leadingToTrailing(of: radioButtonImageView, offset: Constants.nameLeadingOffset)
        nameLabel.ezl.centerYToSuperview()

        proBadgeContainer.ezl.leadingToTrailing(of: nameLabel, offset: Constants.proBadgeLeadingOffset)
        proBadgeContainer.ezl.centerYToSuperview()
        proBadgeContainer.ezl.height(Constants.proBadgeHeight)
        proLabel.ezl.edgesToSuperview(insets: Constants.proInsets)
    }

}
