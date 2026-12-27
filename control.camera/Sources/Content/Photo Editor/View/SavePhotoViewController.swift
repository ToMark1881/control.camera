//  VIPER Template created by Vladyslav Vdovychenko
//
//  SavePhotoViewController.swift
//  control.camera
//

import EZLayout
import UIKit

/// The sheet that asks how to save the photo: a new one or in place of this one
final class SavePhotoViewController: PhotoEditorSheetViewController {

    private enum Layout {
        static let textSpacing: CGFloat = 8.0
        static let sectionSpacing: CGFloat = 16.0
        static let formatHeight: CGFloat = 48.0
        static let formatSpacing: CGFloat = 8.0
        static let formatFontSize: CGFloat = 14.0
        static let captionFontSize: CGFloat = 12.0
        static let borderWidth: CGFloat = 1.0
        static let selectedBorderWidth: CGFloat = 2.0
        static let selectedBackgroundAlpha: CGFloat = 0.15
        static let badgeText = "PRO"
        static let badgeFontSize: CGFloat = 8.0
        static let badgeInset: CGFloat = 5.0
    }

    // MARK: - Injected

    var props: SavePhotoViewProps!
    /// All of them are called when the sheet is gone
    var onCopy: ((_ index: Int) -> Void)?
    var onLockedCopy: (() -> Void)?
    var onReplace: (() -> Void)?

    // MARK: - UI Elements

    private let formatsStackView = UIStackView()
    private lazy var copyTextLabel = makeTextLabel(nil)
    private lazy var copyButton = makeButton("", style: .accent) { [weak self] in
        guard let self = self else { return }

        self.onCopy?(self.selectedIndex)
    }
    private lazy var replaceButton = makeButton(LS.Editor.replace, style: .plain, action: onReplace)
    private lazy var replaceTextLabel = makeTextLabel(props.replaceText)

    // MARK: - Private variables

    private var selectedIndex = 0

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setTitle(LS.Common.save)
        replaceButton.isEnabled = props.isReplaceEnabled

        if props.copies.count > 1 {
            setupFormats()
            [copyTextLabel, copyButton].forEach(contentStackView.addArrangedSubview)
            contentStackView.setCustomSpacing(Layout.sectionSpacing, after: copyTextLabel)
        } else {
            [copyButton, copyTextLabel].forEach(contentStackView.addArrangedSubview)
            contentStackView.setCustomSpacing(Layout.textSpacing, after: copyButton)
            contentStackView.setCustomSpacing(Layout.sectionSpacing, after: copyTextLabel)
        }

        [replaceButton, replaceTextLabel].forEach(contentStackView.addArrangedSubview)
        contentStackView.setCustomSpacing(Layout.textSpacing, after: replaceButton)

        selectCopy(at: props.copies.firstIndex(where: { !$0.isLocked }) ?? 0)
    }

}

private extension SavePhotoViewController {

    func setupFormats() {
        let captionLabel = makeTextLabel(LS.Editor.copyFormat)
        captionLabel.font = .touchSans(weight: .bold, size: Layout.captionFontSize)

        formatsStackView.spacing = Layout.formatSpacing
        formatsStackView.distribution = .fillEqually
        formatsStackView.ezl.height(Layout.formatHeight)

        for (index, copy) in props.copies.enumerated() {
            let button = UIButton(type: .custom)
            button.setTitle(copy.format, for: .normal)
            button.titleLabel?.font = .touchSans(weight: .bold, size: Layout.formatFontSize)
            button.cornerRadius = Constants.buttonCornerRadius
            button.addAction(UIAction { [weak self] _ in
                self?.didTapFormat(at: index)
            }, for: .touchUpInside)

            if copy.isLocked {
                let badgeView = PaywallBadgeView(text: Layout.badgeText, style: .tinted, fontSize: Layout.badgeFontSize)
                button.addSubview(badgeView)
                badgeView.ezl.topToSuperview(offset: Layout.badgeInset)
                badgeView.ezl.trailingToSuperview(offset: Layout.badgeInset)
                button.accessibilityLabel = "\(copy.format), \(Layout.badgeText)"
            }

            formatsStackView.addArrangedSubview(button)
        }

        [captionLabel, formatsStackView].forEach(contentStackView.addArrangedSubview)
        contentStackView.setCustomSpacing(Layout.textSpacing, after: captionLabel)
        contentStackView.setCustomSpacing(Layout.textSpacing, after: formatsStackView)
    }

    func didTapFormat(at index: Int) {
        guard props.copies[index].isLocked else {
            selectCopy(at: index)
            return
        }

        dismiss(animated: true, completion: onLockedCopy)
    }

    func selectCopy(at index: Int) {
        selectedIndex = index
        copyButton.setTitle(props.copies[index].buttonTitle, for: .normal)
        copyTextLabel.text = props.copies[index].text

        for (buttonIndex, view) in formatsStackView.arrangedSubviews.enumerated() {
            let isSelected = buttonIndex == index
            view.borderWidth = isSelected ? Layout.selectedBorderWidth : Layout.borderWidth
            view.borderColor = isSelected ? UIColor.Control.yellow : Constants.borderColor
            view.backgroundColor = isSelected
                ? UIColor.Control.yellow.withAlphaComponent(Layout.selectedBackgroundAlpha)
                : Constants.plainButtonColor
            view.accessibilityTraits = isSelected ? [.button, .selected] : .button
        }

        // The texts can take a different number of lines
        if #available(iOS 16.0, *) {
            sheetPresentationController?.animateChanges {
                sheetPresentationController?.invalidateDetents()
            }
        }
    }

}
