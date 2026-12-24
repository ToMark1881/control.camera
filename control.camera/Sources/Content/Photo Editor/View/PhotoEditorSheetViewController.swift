//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorSheetViewController.swift
//  control.camera
//

import EZLayout
import UIKit

/// The base of the sheets of the editor: a title with a cross, a text and the actions under it
class PhotoEditorSheetViewController: BaseViewController {

    enum ActionStyle {
        case accent
        case plain
        case destructive
    }

    enum Constants {
        static let buttonsSpacing: CGFloat = 12.0
        static let textAlpha: CGFloat = 0.7
        static let buttonCornerRadius: CGFloat = 10.0
        static let borderColor = UIColor.white.withAlphaComponent(0.2)
        static let plainButtonColor = UIColor(white: 0.13, alpha: 1.0)
        fileprivate static let backgroundColor = UIColor(white: 0.08, alpha: 1.0)
        fileprivate static let destructiveColor = UIColor(red: 1.0, green: 0.54, blue: 0.5, alpha: 1.0)
        fileprivate static let disabledTitleColor = UIColor.white.withAlphaComponent(0.45)
        fileprivate static let horizontalInset: CGFloat = 18.5
        fileprivate static let topOffset: CGFloat = 12.0
        fileprivate static let bottomOffset: CGFloat = -8.0
        fileprivate static let tapTargetSize = CGSize(width: 44.0, height: 44.0)
        /// The cross itself ends where the content does
        fileprivate static let closeTrailingOffset: CGFloat = 4.5
        fileprivate static let closeIconSize: CGFloat = 14.0
        fileprivate static let contentTopOffset: CGFloat = 8.0
        fileprivate static let buttonHeight: CGFloat = 56.0
        fileprivate static let buttonInsets = UIEdgeInsets.horizontal(8.0)
        fileprivate static let minimumScaleFactor: CGFloat = 0.7
    }

    /// The height the sheet needs to show the whole content
    var preferredSheetHeight: CGFloat {
        let width = view.bounds.inset(by: view.safeAreaInsets).width
        let targetSize = CGSize(width: width, height: UIView.layoutFittingCompressedSize.height)

        return contentView.systemLayoutSizeFitting(targetSize,
                                                   withHorizontalFittingPriority: .required,
                                                   verticalFittingPriority: .fittingSizeLevel).height
    }

    // MARK: - UI Elements

    let contentStackView = UIStackView()
    private let contentView = UIView()
    private let titleLabel = UILabel()
    private let closeButton = UIButton(type: .system)

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        setupSubviews()
        setupLayout()
    }

    func setTitle(_ title: String) {
        titleLabel.text = title
    }

    func makeTextLabel(_ text: String?) -> UILabel {
        let label = UILabel()
        label.text = text
        label.textColor = UIColor.white.withAlphaComponent(Constants.textAlpha)
        label.font = .touchSans(weight: .regular, size: 14.0)
        label.numberOfLines = 0

        return label
    }

    /// - Parameter action: called when the sheet is gone, nil only closes it
    func makeButton(_ title: String, style: ActionStyle, action: (() -> Void)?) -> UIButton {
        let button: UIButton

        if style == .accent {
            let accentButton = ControlCameraButton()
            accentButton.setup(with: .accentYellow)
            button = accentButton
        } else {
            button = UIButton(type: .system)
            button.setTitleColor(style == .plain ? .white : Constants.destructiveColor, for: .normal)
            button.setTitleColor(Constants.disabledTitleColor, for: .disabled)
            button.backgroundColor = Constants.plainButtonColor
            button.cornerRadius = Constants.buttonCornerRadius
            button.borderWidth = 1.0
            button.borderColor = Constants.borderColor
        }

        button.setTitle(title, for: .normal)
        button.contentEdgeInsets = Constants.buttonInsets
        button.titleLabel?.font = .touchSans(weight: .bold, size: 16.0)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = Constants.minimumScaleFactor
        button.ezl.height(Constants.buttonHeight)
        button.addAction(UIAction { [weak self] _ in
            self?.dismiss(animated: true, completion: action)
        }, for: .touchUpInside)

        return button
    }

}

private extension PhotoEditorSheetViewController {

    func setupUI() {
        view.backgroundColor = Constants.backgroundColor

        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 20.0)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = Constants.minimumScaleFactor
        titleLabel.accessibilityTraits = .header

        let iconConfiguration = UIImage.SymbolConfiguration(pointSize: Constants.closeIconSize, weight: .bold)
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: iconConfiguration), for: .normal)
        closeButton.tintColor = .white
        closeButton.accessibilityLabel = LS.Common.close
        closeButton.addAction(UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        }, for: .touchUpInside)

        contentStackView.axis = .vertical
        contentStackView.spacing = Constants.buttonsSpacing
    }

    func setupSubviews() {
        view.addSubview(contentView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(closeButton)
        contentView.addSubview(contentStackView)
    }

    func setupLayout() {
        contentView.ezl.edgesToSuperview(excluding: .bottom, usingSafeArea: true)

        titleLabel.ezl.topToSuperview(offset: Constants.topOffset)
        titleLabel.ezl.leadingToSuperview(offset: Constants.horizontalInset)
        titleLabel.ezl.trailingToLeading(of: closeButton)
        titleLabel.ezl.height(Constants.tapTargetSize.height)

        closeButton.ezl.topToSuperview(offset: Constants.topOffset)
        closeButton.ezl.trailingToSuperview(offset: Constants.closeTrailingOffset)
        closeButton.ezl.size(Constants.tapTargetSize)

        contentStackView.ezl.topToBottom(of: titleLabel, offset: Constants.contentTopOffset)
        contentStackView.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))
        contentStackView.ezl.bottomToSuperview(offset: Constants.bottomOffset)
    }

}
