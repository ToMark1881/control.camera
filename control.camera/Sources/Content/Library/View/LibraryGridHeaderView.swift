//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryGridHeaderView.swift
//  control.camera
//

import EZLayout
import UIKit

/// The day above its photos
final class LibraryGridHeaderView: UICollectionReusableView {

    private let titleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    func setup(with title: String) {
        titleLabel.text = title
    }

}

// MARK: - Private
private extension LibraryGridHeaderView {

    enum Constants {
        static let horizontalInset: CGFloat = 18.5
        static let fontSize: CGFloat = 12.0
        static let textAlpha: CGFloat = 0.7
    }

    func commonInit() {
        titleLabel.font = .touchSans(weight: .bold, size: Constants.fontSize)
        titleLabel.textColor = UIColor.white.withAlphaComponent(Constants.textAlpha)
        titleLabel.accessibilityTraits = .header

        addSubview(titleLabel)
        titleLabel.ezl.topToSuperview()
        titleLabel.ezl.leadingToSuperview(offset: Constants.horizontalInset)
    }

}
