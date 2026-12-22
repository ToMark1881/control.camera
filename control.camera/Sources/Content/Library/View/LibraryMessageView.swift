//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryMessageView.swift
//  control.camera
//

import EZLayout
import UIKit

/// Why there are no photos to show
final class LibraryMessageView: UIView {

    var onButtonTap: (() -> Void)?

    // MARK: - UI Elements

    private let contentStackView = UIStackView()
    private let wordmarkImageView = UIImageView(image: UIImage(named: "Wordmark"))
    private let titleLabel = UILabel()
    private let textLabel = UILabel()
    private let actionButton = ControlCameraButton()

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    func setup(with props: LibraryMessageViewProps) {
        titleLabel.text = props.title
        textLabel.text = props.text
        actionButton.setTitle(props.buttonTitle, for: .normal)
        actionButton.isHidden = props.buttonTitle == nil
    }

}

// MARK: - Private
private extension LibraryMessageView {

    enum Constants {
        static let fontSize: CGFloat = 12.0
        static let spacing: CGFloat = 12.0
        static let wordmarkSize = CGSize(width: 133.0, height: 16.5)
        static let wordmarkAlpha: CGFloat = 0.6
        static let wordmarkSpacing: CGFloat = 28.0
        static let buttonSpacing: CGFloat = 24.0
        static let buttonSize = CGSize(width: 172.0, height: 44.0)
        static let yieldingPriority = UILayoutPriority(999)
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        contentStackView.axis = .vertical
        contentStackView.alignment = .center
        contentStackView.spacing = Constants.spacing

        wordmarkImageView.tintColor = .white
        wordmarkImageView.alpha = Constants.wordmarkAlpha
        wordmarkImageView.contentMode = .scaleAspectFit

        titleLabel.font = .touchSans(weight: .bold, size: Constants.fontSize)
        textLabel.font = .touchSans(weight: .extraLight, size: Constants.fontSize)

        [titleLabel, textLabel].forEach {
            $0.textColor = .white
            $0.textAlignment = .center
            $0.numberOfLines = 0
        }

        actionButton.setup(with: .accentYellow)
        actionButton.titleLabel?.font = .touchSans(weight: .bold, size: Constants.fontSize)
        actionButton.addAction(UIAction { [weak self] _ in
            self?.onButtonTap?()
        }, for: .touchUpInside)
    }

    func setupSubviews() {
        addSubview(contentStackView)
        contentStackView.addArrangedSubview(wordmarkImageView)
        contentStackView.addArrangedSubview(titleLabel)
        contentStackView.addArrangedSubview(textLabel)
        contentStackView.addArrangedSubview(actionButton)
        contentStackView.setCustomSpacing(Constants.wordmarkSpacing, after: wordmarkImageView)
        contentStackView.setCustomSpacing(Constants.buttonSpacing, after: textLabel)
    }

    func setupLayout() {
        contentStackView.ezl.edgesToSuperview()

        wordmarkImageView.ezl.size(Constants.wordmarkSize, priority: Constants.yieldingPriority)
        actionButton.ezl.size(Constants.buttonSize, priority: Constants.yieldingPriority)
    }

}
