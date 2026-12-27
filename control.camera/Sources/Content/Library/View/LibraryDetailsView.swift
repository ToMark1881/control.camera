//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryDetailsView.swift
//  control.camera
//

import EZLayout
import UIKit

/// One line under the photo: what it was shot with and how
final class LibraryDetailsView: UIView {

    // MARK: - UI Elements

    private let contentStackView = UIStackView()
    private let wordmarkView = UIView()
    private let wordmarkImageView = UIImageView(image: UIImage(named: "Wordmark"))
    private let sourceLabel = UILabel()
    private let detailsLabel = UILabel()

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    func setup(with props: LibraryDetailsViewProps) {
        wordmarkView.isHidden = !props.isShotWithControl
        sourceLabel.text = props.source
        detailsLabel.text = props.details
        accessibilityLabel = props.description
    }

}

// MARK: - Private
private extension LibraryDetailsView {

    enum Constants {
        static let spacing: CGFloat = 8.0
        static let wordmarkSize = CGSize(width: 38.0, height: 4.7)
        static let fontSize: CGFloat = 12.0
        static let detailsMinimumScaleFactor: CGFloat = 0.75
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityTraits = .staticText

        contentStackView.spacing = Constants.spacing
        wordmarkImageView.tintColor = .white
        sourceLabel.font = .touchSans(weight: .bold, size: Constants.fontSize)
        detailsLabel.font = .touchSans(weight: .extraLight, size: Constants.fontSize)
        detailsLabel.textAlignment = .right
        [sourceLabel, detailsLabel].forEach({ $0.textColor = .white })

        // The settings get smaller, so that the name of the preset stays whole
        detailsLabel.adjustsFontSizeToFitWidth = true
        detailsLabel.minimumScaleFactor = Constants.detailsMinimumScaleFactor
        detailsLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        sourceLabel.setContentHuggingPriority(.required, for: .horizontal)
    }

    func setupSubviews() {
        addSubview(contentStackView)
        contentStackView.addArrangedSubview(wordmarkView)
        wordmarkView.addSubview(wordmarkImageView)
        contentStackView.addArrangedSubview(sourceLabel)
        contentStackView.addArrangedSubview(detailsLabel)
    }

    func setupLayout() {
        contentStackView.ezl.edgesToSuperview()
        wordmarkView.ezl.width(Constants.wordmarkSize.width)
        wordmarkImageView.ezl.centerInSuperview()
        wordmarkImageView.ezl.size(Constants.wordmarkSize)
    }

}
