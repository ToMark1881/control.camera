//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallViewController.swift
//  control.camera
//

import EZLayout
import UIKit

final class PaywallViewController: BaseViewController {

    // MARK: - Injected

    var output: PaywallViewOutput!

    // MARK: - UI Elements

    private let contentScrollView = UIScrollView()
    private let contentView = UIView()
    private let restoreButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)
    private let brandLabel = UILabel()
    private let brandBadgeView = PaywallBadgeView(text: Constants.proBadgeText,
                                                  style: .tinted,
                                                  fontSize: Constants.brandBadgeFontSize)
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let tilesScrollView = UIScrollView()
    private let tilesStackView = UIStackView()
    private let plansTitleLabel = UILabel()
    private let plansStackView = UIStackView()
    private let purchaseButton = ControlCameraButton()
    private let statusLabel = UILabel()
    private let legalLabel = UILabel()
    private let redeemCodeButton = UIButton(type: .system)
    private let legalLinksStackView = UIStackView()
    private let privacyPolicyButton = UIButton(type: .system)
    private let termsOfUseButton = UIButton(type: .system)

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
extension PaywallViewController: PaywallViewInput {

    func update(with properties: PaywallViewProperties) {
        subtitleLabel.text = properties.subtitle

        rebuildTiles(with: properties.proFeatureTitles)
        rebuildPlans(with: properties.plans)

        purchaseButton.setTitle(properties.purchaseTitle, for: .normal)

        // The status of the current operation takes the place of the legal line
        statusLabel.text = properties.statusMessage
        statusLabel.isHidden = properties.statusMessage == nil
        legalLabel.text = properties.legalText
        legalLabel.isHidden = properties.legalText == nil || properties.statusMessage != nil

        let alpha = properties.isInteractionEnabled ? 1.0 : Constants.disabledAlpha

        plansStackView.isUserInteractionEnabled = properties.isInteractionEnabled
        plansStackView.alpha = alpha
        purchaseButton.isEnabled = properties.isInteractionEnabled
        purchaseButton.alpha = alpha
        restoreButton.isEnabled = properties.isInteractionEnabled
        redeemCodeButton.isEnabled = properties.isInteractionEnabled
    }

}

// MARK: - Private
private extension PaywallViewController {

    enum Constants {
        static let proBadgeText = "PRO"
        static let brandBadgeFontSize: CGFloat = 10.0

        static let horizontalInset: CGFloat = 18.5
        static let topOffset: CGFloat = 16.0
        static let bottomOffset: CGFloat = -8.0
        static let tapTargetSize: CGFloat = 44.0
        static let cornerRadius: CGFloat = 10.0
        static let gridSpacing: CGFloat = 12.0

        static let brandTopOffset: CGFloat = 20.0
        static let brandBadgeLeadingOffset: CGFloat = 8.0
        static let titleTopOffset: CGFloat = 12.0
        static let subtitleTopOffset: CGFloat = 12.0
        static let tilesTopOffset: CGFloat = 28.0
        /// Leaves a part of the next tile at the edge of any iPhone,
        /// so it is clear that the strip scrolls
        static let tileSize = CGSize(width: 72.0, height: 72.0)
        static let tilesSpacing: CGFloat = 10.0
        static let plansTitleTopOffset: CGFloat = 36.0
        static let plansTopOffset: CGFloat = 12.0
        static let planHeight: CGFloat = 104.0
        static let widePlanHeight: CGFloat = 80.0
        static let purchaseTopOffset: CGFloat = 24.0
        static let purchaseHeight: CGFloat = 56.0
        static let legalTopOffset: CGFloat = 12.0
        static let redeemTopOffset: CGFloat = 12.0
        static let legalLinksSpacing: CGFloat = 24.0

        static let borderWidth: CGFloat = 1.0
        static let borderAlpha: CGFloat = 0.2
        static let secondaryTextAlpha: CGFloat = 0.7
        static let tertiaryTextAlpha: CGFloat = 0.6
        static let disabledAlpha: CGFloat = 0.5
        static let yieldingPriority = UILayoutPriority(999)
    }

    func setupUI() {
        view.backgroundColor = .black

        let secondaryColor = UIColor.white.withAlphaComponent(Constants.secondaryTextAlpha)
        let tertiaryColor = UIColor.white.withAlphaComponent(Constants.tertiaryTextAlpha)

        restoreButton.setTitle(LS.Paywall.restore, for: .normal)
        restoreButton.setTitleColor(tertiaryColor, for: .normal)
        restoreButton.titleLabel?.font = .touchSans(weight: .bold, size: 12.0)
        restoreButton.accessibilityLabel = LS.Paywall.restorePurchases
        restoreButton.addAction(UIAction { [weak self] _ in
            self?.output.onRestoreTap()
        }, for: .touchUpInside)

        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .white
        closeButton.cornerRadius = Constants.cornerRadius
        closeButton.borderWidth = Constants.borderWidth
        closeButton.borderColor = UIColor.white.withAlphaComponent(Constants.borderAlpha)
        closeButton.accessibilityLabel = LS.Common.close
        closeButton.addAction(UIAction { [weak self] _ in
            self?.output.onCloseTap()
        }, for: .touchUpInside)

        brandLabel.text = "control.camera"
        brandLabel.textColor = .white
        brandLabel.font = .touchSans(weight: .bold, size: 12.0)

        titleLabel.text = LS.Paywall.title
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .extraLight, size: 36.0)
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header

        subtitleLabel.textColor = secondaryColor
        subtitleLabel.font = .touchSans(weight: .regular, size: 14.0)
        subtitleLabel.numberOfLines = 0

        tilesScrollView.showsHorizontalScrollIndicator = false
        tilesScrollView.contentInset = .horizontal(Constants.horizontalInset)

        tilesStackView.axis = .horizontal
        tilesStackView.spacing = Constants.tilesSpacing

        plansTitleLabel.text = LS.Paywall.choosePlan
        plansTitleLabel.textColor = tertiaryColor
        plansTitleLabel.font = .touchSans(weight: .bold, size: 12.0)

        plansStackView.axis = .vertical
        plansStackView.spacing = Constants.gridSpacing

        purchaseButton.setup(with: .accentYellow)
        purchaseButton.titleLabel?.font = .touchSans(weight: .bold, size: 15.0)
        purchaseButton.titleLabel?.adjustsFontSizeToFitWidth = true
        purchaseButton.addAction(UIAction { [weak self] _ in
            self?.output.onPurchaseTap()
        }, for: .touchUpInside)

        [statusLabel, legalLabel].forEach {
            $0.textColor = tertiaryColor
            $0.font = .touchSans(weight: .regular, size: 11.0)
            $0.textAlignment = .center
            $0.numberOfLines = 0
        }

        redeemCodeButton.setTitle(LS.Paywall.redeemCode, for: .normal)
        redeemCodeButton.setTitleColor(tertiaryColor, for: .normal)
        redeemCodeButton.titleLabel?.font = .touchSans(weight: .bold, size: 12.0)
        redeemCodeButton.addAction(UIAction { [weak self] _ in
            self?.output.onRedeemCodeTap()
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

        contentView.addSubview(restoreButton)
        contentView.addSubview(closeButton)
        contentView.addSubview(brandLabel)
        contentView.addSubview(brandBadgeView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(tilesScrollView)
        contentView.addSubview(plansTitleLabel)
        contentView.addSubview(plansStackView)
        contentView.addSubview(purchaseButton)
        contentView.addSubview(statusLabel)
        contentView.addSubview(legalLabel)
        contentView.addSubview(redeemCodeButton)
        contentView.addSubview(legalLinksStackView)

        tilesScrollView.addSubview(tilesStackView)

        legalLinksStackView.addArrangedSubview(privacyPolicyButton)
        legalLinksStackView.addArrangedSubview(termsOfUseButton)
    }

    func setupLayout() {
        let horizontalInsets = UIEdgeInsets.horizontal(Constants.horizontalInset)

        contentScrollView.ezl.edgesToSuperview(usingSafeArea: true)

        contentView.ezl.edgesToSuperview()
        contentView.ezl.width(to: contentScrollView)

        restoreButton.ezl.topToSuperview(offset: Constants.topOffset)
        restoreButton.ezl.leadingToSuperview(offset: Constants.horizontalInset)
        restoreButton.ezl.height(Constants.tapTargetSize)

        closeButton.ezl.topToSuperview(offset: Constants.topOffset)
        closeButton.ezl.trailingToSuperview(offset: Constants.horizontalInset)
        closeButton.ezl.size(CGSize(width: Constants.tapTargetSize, height: Constants.tapTargetSize))

        brandLabel.ezl.topToBottom(of: closeButton, offset: Constants.brandTopOffset)
        brandLabel.ezl.leadingToSuperview(offset: Constants.horizontalInset)

        brandBadgeView.ezl.centerY(to: brandLabel)
        brandBadgeView.ezl.leadingToTrailing(of: brandLabel, offset: Constants.brandBadgeLeadingOffset)

        titleLabel.ezl.topToBottom(of: brandLabel, offset: Constants.titleTopOffset)
        titleLabel.ezl.horizontalToSuperview(insets: horizontalInsets)

        subtitleLabel.ezl.topToBottom(of: titleLabel, offset: Constants.subtitleTopOffset)
        subtitleLabel.ezl.horizontalToSuperview(insets: horizontalInsets)

        tilesScrollView.ezl.topToBottom(of: subtitleLabel, offset: Constants.tilesTopOffset)
        tilesScrollView.ezl.horizontalToSuperview()
        tilesScrollView.ezl.height(Constants.tileSize.height)

        tilesStackView.ezl.edgesToSuperview()
        tilesStackView.ezl.heightToSuperview()

        plansTitleLabel.ezl.topToBottom(of: tilesScrollView, offset: Constants.plansTitleTopOffset)
        plansTitleLabel.ezl.horizontalToSuperview(insets: horizontalInsets)

        plansStackView.ezl.topToBottom(of: plansTitleLabel, offset: Constants.plansTopOffset)
        plansStackView.ezl.horizontalToSuperview(insets: horizontalInsets)

        purchaseButton.ezl.topToBottom(of: plansStackView, offset: Constants.purchaseTopOffset)
        purchaseButton.ezl.horizontalToSuperview(insets: horizontalInsets)
        purchaseButton.ezl.height(Constants.purchaseHeight)

        // statusLabel and legalLabel share one place: only one is visible
        statusLabel.ezl.topToBottom(of: purchaseButton, offset: Constants.legalTopOffset)
        statusLabel.ezl.horizontalToSuperview(insets: horizontalInsets)

        legalLabel.ezl.topToBottom(of: purchaseButton, offset: Constants.legalTopOffset)
        legalLabel.ezl.horizontalToSuperview(insets: horizontalInsets)

        redeemCodeButton.ezl.topToBottom(of: legalLabel, offset: Constants.redeemTopOffset, relation: .greaterThanOrEqual)
        redeemCodeButton.ezl.topToBottom(of: statusLabel, offset: Constants.redeemTopOffset, relation: .greaterThanOrEqual)
        redeemCodeButton.ezl.topToBottom(of: purchaseButton, offset: Constants.redeemTopOffset, priority: .defaultLow)
        redeemCodeButton.ezl.centerXToSuperview()
        redeemCodeButton.ezl.height(Constants.tapTargetSize)

        legalLinksStackView.ezl.topToBottom(of: redeemCodeButton)
        legalLinksStackView.ezl.centerXToSuperview()
        legalLinksStackView.ezl.height(Constants.tapTargetSize)
        legalLinksStackView.ezl.bottomToSuperview(offset: Constants.bottomOffset)
    }

    func rebuildTiles(with titles: [String]) {
        guard tilesStackView.arrangedSubviews.count != titles.count else { return }

        tilesStackView.arrangedSubviews.forEach({ $0.removeFromSuperview() })
        titles.forEach({ tilesStackView.addArrangedSubview(makeTileView(title: $0)) })
    }

    func makeTileView(title: String) -> UIView {
        let tileView = PaywallProTileView()
        tileView.title = title
        tileView.ezl.width(Constants.tileSize.width, priority: Constants.yieldingPriority)

        return tileView
    }

    func rebuildPlans(with plans: [PaywallPlanViewProperties]) {
        plansStackView.arrangedSubviews.forEach({ $0.removeFromSuperview() })

        let rowStackView = UIStackView()
        rowStackView.axis = .horizontal
        rowStackView.spacing = Constants.gridSpacing
        rowStackView.distribution = .fillEqually
        rowStackView.ezl.height(Constants.planHeight, priority: Constants.yieldingPriority)

        for (index, plan) in plans.enumerated() {
            let planView = PaywallPlanView(properties: plan)

            planView.addAction(UIAction { [weak self] _ in
                self?.output.didSelectPlan(at: index)
            }, for: .touchUpInside)

            if plan.isWide {
                planView.ezl.height(Constants.widePlanHeight, priority: Constants.yieldingPriority)
                plansStackView.addArrangedSubview(planView)
            } else {
                rowStackView.addArrangedSubview(planView)
            }
        }

        plansStackView.addArrangedSubview(rowStackView)
    }

}
