//
//  PaywallPlanView.swift
//  control.camera
//

import EZLayout
import UIKit

final class PaywallPlanView: UIControl {

    // MARK: - UI Elements

    // Holds the border: a layer border of the tile itself would be drawn over the badge
    private let backgroundView = UIView()
    private let labelsStackView = UIStackView()
    private let titleLabel = UILabel()
    private let priceLabel = UILabel()
    private let periodLabel = UILabel()
    private let badgeView: PaywallBadgeView?

    // MARK: - Lifecycle

    init(properties: PaywallPlanViewProperties) {
        badgeView = properties.badge.map({ PaywallBadgeView(text: $0,
                                                            style: .filled,
                                                            fontSize: Constants.badgeFontSize) })
        super.init(frame: .zero)

        setupAppearance(with: properties)
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet {
            alpha = isHighlighted ? Constants.highlightedAlpha : 1.0
        }
    }

}

// MARK: - Private
private extension PaywallPlanView {

    enum Constants {
        static let cornerRadius: CGFloat = 10.0
        static let labelsSpacing: CGFloat = 6.0
        static let labelsHorizontalInset: CGFloat = 4.0
        static let badgeFontSize: CGFloat = 9.0
        static let selectedBorderWidth: CGFloat = 2.0
        static let borderWidth: CGFloat = 1.0
        static let selectedBackgroundAlpha: CGFloat = 0.12
        static let borderAlpha: CGFloat = 0.2
        static let periodAlpha: CGFloat = 0.7
        static let highlightedAlpha: CGFloat = 0.6
    }

    func setupAppearance(with properties: PaywallPlanViewProperties) {
        backgroundView.isUserInteractionEnabled = false
        backgroundView.cornerRadius = Constants.cornerRadius

        if properties.isSelected {
            backgroundView.backgroundColor = UIColor.Control.yellow.withAlphaComponent(Constants.selectedBackgroundAlpha)
            backgroundView.borderWidth = Constants.selectedBorderWidth
            backgroundView.borderColor = UIColor.Control.yellow
        } else {
            backgroundView.backgroundColor = .clear
            backgroundView.borderWidth = Constants.borderWidth
            backgroundView.borderColor = UIColor.white.withAlphaComponent(Constants.borderAlpha)
        }

        labelsStackView.axis = .vertical
        labelsStackView.alignment = .center
        labelsStackView.spacing = Constants.labelsSpacing
        labelsStackView.isUserInteractionEnabled = false

        titleLabel.text = properties.title
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 12.0)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7

        priceLabel.text = properties.price
        priceLabel.textColor = .white
        priceLabel.font = .touchSans(weight: .extraLight, size: 22.0)
        priceLabel.adjustsFontSizeToFitWidth = true
        priceLabel.minimumScaleFactor = 0.6

        periodLabel.text = properties.period
        periodLabel.textColor = UIColor.white.withAlphaComponent(Constants.periodAlpha)
        periodLabel.font = .touchSans(weight: .regular, size: 11.0)
        periodLabel.adjustsFontSizeToFitWidth = true
        periodLabel.minimumScaleFactor = 0.7

        isAccessibilityElement = true
        accessibilityTraits = properties.isSelected ? [.button, .selected] : .button
        accessibilityLabel = [properties.title, properties.price, properties.period, properties.badge]
            .compactMap({ $0 })
            .joined(separator: ", ")
    }

    func setupSubviews() {
        addSubview(backgroundView)
        addSubview(labelsStackView)

        labelsStackView.addArrangedSubview(titleLabel)
        labelsStackView.addArrangedSubview(priceLabel)
        labelsStackView.addArrangedSubview(periodLabel)

        if let badgeView = badgeView {
            addSubview(badgeView)
        }
    }

    func setupLayout() {
        backgroundView.ezl.edgesToSuperview()

        labelsStackView.ezl.centerYToSuperview()
        labelsStackView.ezl.horizontalToSuperview(insets: .horizontal(Constants.labelsHorizontalInset))

        // The badge sits on the top border, half outside of the tile
        badgeView?.ezl.centerXToSuperview()
        badgeView?.ezl.centerY(to: self, topAnchor)
    }

}
