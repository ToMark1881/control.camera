//
//  MessageView.swift
//  control.camera
//

import EZLayout
import UIKit

/// A short confirmation at the top of the camera, goes away by itself
final class MessageView: UIView {

    // MARK: - UI Elements

    private let titleLabel = UILabel()

    // MARK: - Lifecycle

    init(text: String) {
        super.init(frame: .zero)

        setupAppearance(text: text)
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func showAndRemove() {
        alpha = 0.0

        UIView.animate(withDuration: Constants.fadeDuration, animations: {
            self.alpha = 1.0
        }, completion: { _ in
            UIAccessibility.post(notification: .announcement, argument: self.titleLabel.text)
            UIView.animate(withDuration: Constants.fadeDuration, delay: Constants.duration, animations: {
                self.alpha = 0.0
            }, completion: { _ in
                self.removeFromSuperview()
            })
        })
    }

}

// MARK: - Private
private extension MessageView {

    enum Constants {
        static let backgroundColor = UIColor(white: 0.08, alpha: 1.0)
        static let cornerRadius: CGFloat = 14.0
        static let borderWidth: CGFloat = 1.0
        static let borderAlpha: CGFloat = 0.28
        static let insets: UIEdgeInsets = .uniform(18.0)
        static let fadeDuration: TimeInterval = 0.25
        static let duration: TimeInterval = 1.8
    }

    func setupAppearance(text: String) {
        isUserInteractionEnabled = false
        backgroundColor = Constants.backgroundColor
        cornerRadius = Constants.cornerRadius
        borderWidth = Constants.borderWidth
        borderColor = UIColor.white.withAlphaComponent(Constants.borderAlpha)

        titleLabel.text = text
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 15.0)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
    }

    func setupSubviews() {
        addSubview(titleLabel)
    }

    func setupLayout() {
        titleLabel.ezl.edgesToSuperview(insets: Constants.insets)
    }

}
