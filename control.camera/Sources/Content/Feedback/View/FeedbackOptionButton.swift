//
//  FeedbackOptionButton.swift
//  control.camera
//

import EZLayout
import UIKit

/// An answer or a reason of the feedback sheet
final class FeedbackOptionButton: UIButton {

    private enum Constants {
        static let cornerRadius: CGFloat = 10.0
        static let borderWidth: CGFloat = 1.0
        static let selectedBorderWidth: CGFloat = 2.0
        static let borderAlpha: CGFloat = 0.28
        static let backgroundAlpha: CGFloat = 0.06
        static let selectedBackgroundAlpha: CGFloat = 0.12
        static let highlightedAlpha: CGFloat = 0.6
        static let titleInset: CGFloat = 6.0
    }

    override var isSelected: Bool {
        didSet { updateAppearance() }
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? Constants.highlightedAlpha : 1.0 }
    }

    // MARK: - Lifecycle

    init(title: String? = nil, fontSize: CGFloat) {
        super.init(frame: .zero)

        setTitle(title, for: .normal)
        setTitleColor(.white, for: .normal)
        titleLabel?.font = .touchSans(weight: .bold, size: fontSize)
        titleLabel?.numberOfLines = 0
        titleLabel?.textAlignment = .center
        contentEdgeInsets = .horizontal(Constants.titleInset)
        cornerRadius = Constants.cornerRadius
        updateAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateAppearance() {
        let color = isSelected ? UIColor.Control.yellow : .white

        backgroundColor = color.withAlphaComponent(isSelected ? Constants.selectedBackgroundAlpha : Constants.backgroundAlpha)
        borderWidth = isSelected ? Constants.selectedBorderWidth : Constants.borderWidth
        borderColor = isSelected ? color : color.withAlphaComponent(Constants.borderAlpha)
    }

}
