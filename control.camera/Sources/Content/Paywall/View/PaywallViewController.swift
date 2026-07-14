//  VIPER Template created by Vladyslav Vdovychenko
//
//  PaywallViewController.swift
//  control.camera
//

import UIKit

final class PaywallViewController: BaseViewController {

    // MARK: - Injected

    var output: PaywallViewOutput!

    // MARK: - UI

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let plansStackView = UIStackView()
    private let statusLabel = UILabel()
    private let restoreButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        output.onViewDidLoad()
    }

}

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

private extension PaywallViewController {

    func setupUI() {
        view.backgroundColor = .black

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "control.camera"
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 28.0)
        titleLabel.textAlignment = .center
        view.addSubview(titleLabel)

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.text = "Unlock the PRO controls"
        subtitleLabel.textColor = .lightGray
        subtitleLabel.font = .touchSans(weight: .regular, size: 16.0)
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        view.addSubview(subtitleLabel)

        plansStackView.translatesAutoresizingMaskIntoConstraints = false
        plansStackView.axis = .vertical
        plansStackView.spacing = 12.0
        plansStackView.distribution = .fillEqually
        view.addSubview(plansStackView)

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.textColor = .lightGray
        statusLabel.font = .touchSans(weight: .regular, size: 14)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        view.addSubview(statusLabel)

        restoreButton.translatesAutoresizingMaskIntoConstraints = false
        restoreButton.setTitle("Restore Purchases", for: .normal)
        restoreButton.setTitleColor(.lightGray, for: .normal)
        restoreButton.titleLabel?.font = .touchSans(weight: .semiBold, size: 15.0)
        restoreButton.addTarget(self, action: #selector(didTapRestore), for: .touchUpInside)
        view.addSubview(restoreButton)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 64.0),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24.0),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24.0),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12.0),
            subtitleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24.0),
            subtitleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24.0),

            plansStackView.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 32.0),
            plansStackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24.0),
            plansStackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24.0),

            statusLabel.topAnchor.constraint(equalTo: plansStackView.bottomAnchor, constant: 16.0),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24.0),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24.0),

            restoreButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16.0),
            restoreButton.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    func rebuildPlanButtons(with plans: [PaywallPlanViewProperties]) {
        plansStackView.arrangedSubviews.forEach({ $0.removeFromSuperview() })

        for (index, plan) in plans.enumerated() {
            let button = ControlCameraButton()
            button.setup(with: .accentYellow)
            
            button.setTitle("\(plan.title) — \(plan.price)", for: .normal)
            button.titleLabel?.font = .touchSans(weight: .semiBold, size: 18)
            button.heightAnchor.constraint(equalToConstant: 50.0).isActive = true
            
            button.addAction(.init(handler: { [weak self] _ in
                self?.output.didSelectPlan(at: index)
            }), for: .touchUpInside)

            plansStackView.addArrangedSubview(button)
        }
    }

    @objc func didTapRestore() {
        output.onRestoreTap()
    }

}
