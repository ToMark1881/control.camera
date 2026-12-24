//
//  PaywallGateViewController.swift
//  control.camera
//

import EZLayout
import UIKit

/// The compact paywall: a sheet over the camera that names
/// the PRO feature the user has just tried to use
final class PaywallGateViewController: BaseViewController {

    // MARK: - Injected

    var output: PaywallViewOutput!

    // MARK: - UI Elements

    private let contentScrollView = UIScrollView()
    private let contentView = UIView()
    private let tileView = PaywallProTileView()
    private let headerStackView = UIStackView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let unlocksLabel = UILabel()
    private let purchaseButton = ControlCameraButton()
    private let allPlansButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)
    private let footerStackView = UIStackView()
    private let statusLabel = UILabel()
    private let legalLabel = UILabel()
    private let restoreButton = UIButton(type: .system)
    private let legalLinksStackView = UIStackView()
    private let privacyPolicyButton = UIButton(type: .system)
    private let termsOfUseButton = UIButton(type: .system)

    /// The height the sheet needs to show the whole content
    var preferredSheetHeight: CGFloat {
        // The content is as wide as the safe area: a side system bar makes it narrower
        let width = view.bounds.inset(by: view.safeAreaInsets).width
        let targetSize = CGSize(width: width, height: UIView.layoutFittingCompressedSize.height)

        return contentView.systemLayoutSizeFitting(targetSize,
                                                   withHorizontalFittingPriority: .required,
                                                   verticalFittingPriority: .fittingSizeLevel).height
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        setupSubviews()
        setupLayout()

        output.onViewDidLoad()
    }

}

// MARK: - PaywallViewInput
extension PaywallGateViewController: PaywallViewInput {

    func update(with properties: PaywallViewProperties) {
        tileView.title = properties.gate?.tileTitle
        titleLabel.text = properties.gate?.title
        descriptionLabel.text = properties.gate?.description
        unlocksLabel.text = properties.gate?.unlocksText
        allPlansButton.setTitle(properties.gate?.allPlansTitle, for: .normal)

        purchaseButton.setTitle(properties.purchaseTitle, for: .normal)

        // The status of the current operation takes the place of the legal line
        statusLabel.text = properties.statusMessage
        statusLabel.isHidden = properties.statusMessage == nil
        legalLabel.text = properties.legalText
        legalLabel.isHidden = properties.legalText == nil || properties.statusMessage != nil

        purchaseButton.isEnabled = properties.isInteractionEnabled
        purchaseButton.alpha = properties.isInteractionEnabled ? 1.0 : Constants.disabledAlpha
        allPlansButton.isEnabled = properties.isInteractionEnabled
        restoreButton.isEnabled = properties.isInteractionEnabled

        // The texts change the height of the content
        if #available(iOS 16.0, *) {
            sheetPresentationController?.invalidateDetents()
        }
    }

}

// MARK: - Private
private extension PaywallGateViewController {

    enum Constants {
        static let backgroundColor = UIColor(white: 0.05, alpha: 1.0)
        static let horizontalInset: CGFloat = 18.5
        static let topOffset: CGFloat = 32.0
        static let bottomOffset: CGFloat = -8.0
        static let tapTargetSize: CGFloat = 44.0
        static let tileSize = CGSize(width: 80.0, height: 80.0)
        static let headerLeadingOffset: CGFloat = 16.0
        static let headerSpacing: CGFloat = 6.0
        static let unlocksTopOffset: CGFloat = 20.0
        static let purchaseTopOffset: CGFloat = 20.0
        static let purchaseHeight: CGFloat = 56.0
        static let buttonsTopOffset: CGFloat = 4.0
        static let buttonsSpacing: CGFloat = -12.0
        static let allPlansMinimumScaleFactor: CGFloat = 0.7
        static let footerTopOffset: CGFloat = 4.0
        static let legalLinksSpacing: CGFloat = 24.0
        static let secondaryTextAlpha: CGFloat = 0.7
        static let tertiaryTextAlpha: CGFloat = 0.6
        static let disabledAlpha: CGFloat = 0.5
    }

    func setupUI() {
        view.backgroundColor = Constants.backgroundColor

        let secondaryColor = UIColor.white.withAlphaComponent(Constants.secondaryTextAlpha)
        let tertiaryColor = UIColor.white.withAlphaComponent(Constants.tertiaryTextAlpha)

        headerStackView.axis = .vertical
        headerStackView.spacing = Constants.headerSpacing

        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 18.0)
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header

        [descriptionLabel, unlocksLabel].forEach {
            $0.textColor = secondaryColor
            $0.font = .touchSans(weight: .regular, size: 13.0)
            $0.numberOfLines = 0
        }

        purchaseButton.setup(with: .accentYellow)
        purchaseButton.titleLabel?.font = .touchSans(weight: .bold, size: 15.0)
        purchaseButton.titleLabel?.adjustsFontSizeToFitWidth = true
        purchaseButton.addAction(UIAction { [weak self] _ in
            self?.output.onPurchaseTap()
        }, for: .touchUpInside)

        allPlansButton.setTitleColor(.white, for: .normal)
        allPlansButton.titleLabel?.font = .touchSans(weight: .bold, size: 12.0)
        allPlansButton.titleLabel?.adjustsFontSizeToFitWidth = true
        allPlansButton.titleLabel?.minimumScaleFactor = Constants.allPlansMinimumScaleFactor
        allPlansButton.addAction(UIAction { [weak self] _ in
            self?.output.onAllPlansTap()
        }, for: .touchUpInside)

        closeButton.setTitle(LS.Common.notNow, for: .normal)
        closeButton.setTitleColor(tertiaryColor, for: .normal)
        closeButton.titleLabel?.font = .touchSans(weight: .bold, size: 12.0)
        closeButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        closeButton.addAction(UIAction { [weak self] _ in
            self?.output.onCloseTap()
        }, for: .touchUpInside)

        footerStackView.axis = .vertical

        [statusLabel, legalLabel].forEach {
            $0.textColor = tertiaryColor
            $0.font = .touchSans(weight: .regular, size: 11.0)
            $0.textAlignment = .center
            $0.numberOfLines = 0
        }

        restoreButton.setTitle(LS.Paywall.restorePurchases, for: .normal)
        restoreButton.setTitleColor(tertiaryColor, for: .normal)
        restoreButton.titleLabel?.font = .touchSans(weight: .bold, size: 12.0)
        restoreButton.addAction(UIAction { [weak self] _ in
            self?.output.onRestoreTap()
        }, for: .touchUpInside)

        legalLinksStackView.axis = .horizontal
        legalLinksStackView.spacing = Constants.legalLinksSpacing

        privacyPolicyButton.setTitle(LS.Paywall.privacyPolicy, for: .normal)
        privacyPolicyButton.addAction(UIAction { [weak self] _ in
            self?.output.onPrivacyPolicyTap()
        }, for: .touchUpInside)

        termsOfUseButton.setTitle(LS.Paywall.termsOfUse, for: .normal)
        termsOfUseButton.addAction(UIAction { [weak self] _ in
            self?.output.onTermsOfUseTap()
        }, for: .touchUpInside)

        [privacyPolicyButton, termsOfUseButton].forEach {
            $0.setTitleColor(tertiaryColor, for: .normal)
            $0.titleLabel?.font = .touchSans(weight: .regular, size: 11.0)
            $0.accessibilityTraits = .link
        }
    }

    func setupSubviews() {
        view.addSubview(contentScrollView)

        contentScrollView.addSubview(contentView)

        contentView.addSubview(tileView)
        contentView.addSubview(headerStackView)
        contentView.addSubview(unlocksLabel)
        contentView.addSubview(purchaseButton)
        contentView.addSubview(allPlansButton)
        contentView.addSubview(closeButton)
        contentView.addSubview(footerStackView)
        contentView.addSubview(restoreButton)
        contentView.addSubview(legalLinksStackView)

        headerStackView.addArrangedSubview(titleLabel)
        headerStackView.addArrangedSubview(descriptionLabel)

        footerStackView.addArrangedSubview(statusLabel)
        footerStackView.addArrangedSubview(legalLabel)

        legalLinksStackView.addArrangedSubview(privacyPolicyButton)
        legalLinksStackView.addArrangedSubview(termsOfUseButton)
    }

    func setupLayout() {
        let horizontalInsets = UIEdgeInsets.horizontal(Constants.horizontalInset)

        contentScrollView.ezl.edgesToSuperview(usingSafeArea: true)

        contentView.ezl.edgesToSuperview()
        contentView.ezl.width(to: contentScrollView)

        tileView.ezl.topToSuperview(offset: Constants.topOffset)
        tileView.ezl.leadingToSuperview(offset: Constants.horizontalInset)
        tileView.ezl.size(Constants.tileSize)

        // A header that is higher than the tile grows down and moves the text under it
        headerStackView.ezl.topToSuperview(offset: Constants.topOffset, relation: .greaterThanOrEqual)
        headerStackView.ezl.centerY(to: tileView, priority: .defaultLow)
        headerStackView.ezl.leadingToTrailing(of: tileView, offset: Constants.headerLeadingOffset)
        headerStackView.ezl.trailingToSuperview(offset: Constants.horizontalInset)

        unlocksLabel.ezl.topToBottom(of: tileView, offset: Constants.unlocksTopOffset, relation: .greaterThanOrEqual)
        unlocksLabel.ezl.topToBottom(of: tileView, offset: Constants.unlocksTopOffset, priority: .defaultLow)
        unlocksLabel.ezl.topToBottom(of: headerStackView, offset: Constants.unlocksTopOffset, relation: .greaterThanOrEqual)
        unlocksLabel.ezl.horizontalToSuperview(insets: horizontalInsets)

        purchaseButton.ezl.topToBottom(of: unlocksLabel, offset: Constants.purchaseTopOffset)
        purchaseButton.ezl.horizontalToSuperview(insets: horizontalInsets)
        purchaseButton.ezl.height(Constants.purchaseHeight)

        allPlansButton.ezl.topToBottom(of: purchaseButton, offset: Constants.buttonsTopOffset)
        allPlansButton.ezl.leadingToSuperview(offset: Constants.horizontalInset)
        allPlansButton.ezl.trailingToLeading(of: closeButton, offset: Constants.buttonsSpacing, relation: .lessThanOrEqual)
        allPlansButton.ezl.height(Constants.tapTargetSize)

        closeButton.ezl.topToBottom(of: purchaseButton, offset: Constants.buttonsTopOffset)
        closeButton.ezl.trailingToSuperview(offset: Constants.horizontalInset)
        closeButton.ezl.height(Constants.tapTargetSize)

        footerStackView.ezl.topToBottom(of: allPlansButton, offset: Constants.footerTopOffset)
        footerStackView.ezl.horizontalToSuperview(insets: horizontalInsets)

        restoreButton.ezl.topToBottom(of: footerStackView)
        restoreButton.ezl.centerXToSuperview()
        restoreButton.ezl.height(Constants.tapTargetSize)

        legalLinksStackView.ezl.topToBottom(of: restoreButton)
        legalLinksStackView.ezl.centerXToSuperview()
        legalLinksStackView.ezl.height(Constants.tapTargetSize)
        legalLinksStackView.ezl.bottomToSuperview(offset: Constants.bottomOffset)
    }

}
