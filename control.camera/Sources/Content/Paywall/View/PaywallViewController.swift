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

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let plansStackView = UIStackView()
    private let statusLabel = UILabel()
    private let restoreButton = UIButton(type: .system)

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
        rebuildPlanButtons(with: properties.plans)

        statusLabel.text = properties.statusMessage
        statusLabel.isHidden = properties.statusMessage == nil

        plansStackView.isUserInteractionEnabled = properties.isInteractionEnabled
        plansStackView.alpha = properties.isInteractionEnabled ? 1.0 : 0.5
        restoreButton.isEnabled = properties.isInteractionEnabled
    }

}

// MARK: - Private
private extension PaywallViewController {

    enum Constants {
        static let horizontalInset: CGFloat = 24.0
        static let titleTopOffset: CGFloat = 64.0
        static let subtitleTopOffset: CGFloat = 12.0
        static let plansTopOffset: CGFloat = 32.0
        static let plansSpacing: CGFloat = 12.0
        static let statusTopOffset: CGFloat = 16.0
        static let restoreBottomOffset: CGFloat = -16.0
        static let planButtonHeight: CGFloat = 50.0
        static let yieldingPriority = UILayoutPriority(999)
    }

    func setupUI() {
        view.backgroundColor = .black

        titleLabel.text = "control.camera"
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 28.0)
        titleLabel.textAlignment = .center

        subtitleLabel.text = "Unlock the PRO controls"
        subtitleLabel.textColor = .lightGray
        subtitleLabel.font = .touchSans(weight: .regular, size: 16.0)
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        plansStackView.axis = .vertical
        plansStackView.spacing = Constants.plansSpacing
        plansStackView.distribution = .fillEqually

        statusLabel.textColor = .lightGray
        statusLabel.font = .touchSans(weight: .regular, size: 14)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0

        restoreButton.setTitle("Restore Purchases", for: .normal)
        restoreButton.setTitleColor(.lightGray, for: .normal)
        restoreButton.titleLabel?.font = .touchSans(weight: .semiBold, size: 15.0)
        restoreButton.addAction(UIAction { [weak self] _ in
            self?.output.onRestoreTap()
        }, for: .touchUpInside)
    }

    func setupSubviews() {
        view.addSubview(titleLabel)
        view.addSubview(subtitleLabel)
        view.addSubview(plansStackView)
        view.addSubview(statusLabel)
        view.addSubview(restoreButton)
    }

    func setupLayout() {
        titleLabel.ezl.topToSuperview(offset: Constants.titleTopOffset, usingSafeArea: true)
        titleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))

        subtitleLabel.ezl.topToBottom(of: titleLabel, offset: Constants.subtitleTopOffset)
        subtitleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))

        plansStackView.ezl.topToBottom(of: subtitleLabel, offset: Constants.plansTopOffset)
        plansStackView.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))

        statusLabel.ezl.topToBottom(of: plansStackView, offset: Constants.statusTopOffset)
        statusLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))

        restoreButton.ezl.bottomToSuperview(offset: Constants.restoreBottomOffset, usingSafeArea: true)
        restoreButton.ezl.centerXToSuperview()
    }

    func rebuildPlanButtons(with plans: [PaywallPlanViewProperties]) {
        plansStackView.arrangedSubviews.forEach({ $0.removeFromSuperview() })

        for (index, plan) in plans.enumerated() {
            let button = ControlCameraButton()
            button.setup(with: .accentYellow)

            button.setTitle("\(plan.title) — \(plan.price)", for: .normal)
            button.titleLabel?.font = .touchSans(weight: .semiBold, size: 18)

            button.addAction(.init(handler: { [weak self] _ in
                self?.output.didSelectPlan(at: index)
            }), for: .touchUpInside)

            plansStackView.addArrangedSubview(button)
            button.ezl.height(Constants.planButtonHeight, priority: Constants.yieldingPriority)
        }
    }

}
