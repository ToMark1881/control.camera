//
//  ControlGroupHeaderView.swift
//  control.camera
//

import EZLayout
import UIKit

class ControlGroupHeaderView: UITableViewHeaderFooterView {

    static let preferredHeight: CGFloat = 40.0

    let titleLabel = UILabel()

    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

}

private extension ControlGroupHeaderView {

    enum Constants {
        static let titleFontSize: CGFloat = 17.0
        static let titleHorizontalInset: CGFloat = 16.0
        static let titleBottomOffset: CGFloat = -8.0
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        contentView.backgroundColor = .black

        titleLabel.textColor = .Control.yellow
        titleLabel.font = .touchSans(weight: .bold, size: Constants.titleFontSize)
    }

    func setupSubviews() {
        contentView.addSubview(titleLabel)
    }

    func setupLayout() {
        titleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.titleHorizontalInset))
        titleLabel.ezl.bottomToSuperview(offset: Constants.titleBottomOffset)
    }

}
