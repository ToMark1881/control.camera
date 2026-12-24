//
//  PaywallProTileView.swift
//  control.camera
//

import EZLayout
import UIKit

/// A control module of the camera grid with the PRO badge
final class PaywallProTileView: UIView {

    // MARK: - UI Elements

    private let titleLabel = UILabel()
    private let badgeView = PaywallBadgeView(text: Constants.proBadgeText,
                                             style: .tinted,
                                             fontSize: Constants.badgeFontSize)

    var title: String? {
        didSet {
            (titleLabel.text, titleLabel.numberOfLines) = title?.tileTitle ?? (nil, 1)
            titleLabel.accessibilityLabel = title.map({ "\($0), \(Constants.proBadgeText)" })
        }
    }

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)

        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

}

// MARK: - Private
private extension PaywallProTileView {

    enum Constants {
        static let proBadgeText = "PRO"
        static let badgeFontSize: CGFloat = 8.0
        static let badgeInset: CGFloat = 6.0
        static let titleInset: CGFloat = 4.0
        static let cornerRadius: CGFloat = 10.0
        static let borderWidth: CGFloat = 1.0
        static let borderAlpha: CGFloat = 0.6
    }

    func setupAppearance() {
        cornerRadius = Constants.cornerRadius
        borderWidth = Constants.borderWidth
        borderColor = UIColor.Control.yellow.withAlphaComponent(Constants.borderAlpha)

        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 12.0)
        titleLabel.textAlignment = .center
        titleLabel.adjustsFontSizeToFitWidth = true
    }

    func setupSubviews() {
        addSubview(titleLabel)
        addSubview(badgeView)
    }

    func setupLayout() {
        titleLabel.ezl.centerYToSuperview()
        titleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.titleInset))

        badgeView.ezl.topToSuperview(offset: Constants.badgeInset)
        badgeView.ezl.trailingToSuperview(offset: Constants.badgeInset)
    }

}
