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

    private let closeButton = UIButton(type: .system)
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

        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .lightGray
        closeButton.addTarget(self, action: #selector(didTapClose), for: .touchUpInside)
        view.addSubview(closeButton)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "control.camera PRO"
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(ofSize: 28.0, weight: .bold)
        titleLabel.textAlignment = .center
        view.addSubview(titleLabel)

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.text = "Unlock the Red, Green, Blue\nand Noise controls"
        subtitleLabel.textColor = .lightGray
        subtitleLabel.font = .systemFont(ofSize: 16.0)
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
        statusLabel.font = .systemFont(ofSize: 14.0)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        view.addSubview(statusLabel)

        restoreButton.translatesAutoresizingMaskIntoConstraints = false
        restoreButton.setTitle("Restore Purchases", for: .normal)
        restoreButton.setTitleColor(.lightGray, for: .normal)
        restoreButton.titleLabel?.font = .systemFont(ofSize: 15.0)
        restoreButton.addTarget(self, action: #selector(didTapRestore), for: .touchUpInside)
        view.addSubview(restoreButton)

        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16.0),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16.0),
            closeButton.widthAnchor.constraint(equalToConstant: 32.0),
            closeButton.heightAnchor.constraint(equalToConstant: 32.0),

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
            let button = UIButton(type: .system)
            button.tag = index
            button.setTitle("\(plan.title) — \(plan.price)", for: .normal)
            button.setTitleColor(.white, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 17.0, weight: .semibold)
            button.layer.borderColor = UIColor.white.cgColor
            button.layer.borderWidth = 1.0
            button.layer.cornerRadius = 12.0
            button.heightAnchor.constraint(equalToConstant: 52.0).isActive = true
            button.addTarget(self, action: #selector(didTapPlan(_:)), for: .touchUpInside)

            plansStackView.addArrangedSubview(button)
        }
    }

    @objc func didTapPlan(_ sender: UIButton) {
        output.didSelectPlan(at: sender.tag)
    }

    @objc func didTapClose() {
        output.onCloseTap()
    }

    @objc func didTapRestore() {
        output.onRestoreTap()
    }

}
