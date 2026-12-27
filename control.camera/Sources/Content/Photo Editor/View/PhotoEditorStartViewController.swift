//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorStartViewController.swift
//  control.camera
//

import UIKit

/// The sheet that asks what the edit starts from
final class PhotoEditorStartViewController: PhotoEditorSheetViewController {

    private enum Layout {
        static let textSpacing: CGFloat = 8.0
        static let sectionSpacing: CGFloat = 16.0
    }

    // MARK: - Injected

    var props: PhotoEditorStartViewProps!
    /// Called with the index of the option when the sheet is gone
    var onSelect: ((Int) -> Void)?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setTitle(props.title)

        let textLabel = makeTextLabel(props.text)
        contentStackView.addArrangedSubview(textLabel)
        contentStackView.setCustomSpacing(Layout.sectionSpacing, after: textLabel)

        for (index, option) in props.options.enumerated() {
            let button = makeButton(option.title, style: option.isHighlighted ? .accent : .plain) { [weak self] in
                self?.onSelect?(index)
            }
            contentStackView.addArrangedSubview(button)

            guard let text = option.text else { continue }

            let label = makeTextLabel(text)
            contentStackView.setCustomSpacing(Layout.textSpacing, after: button)
            contentStackView.addArrangedSubview(label)
            contentStackView.setCustomSpacing(Layout.sectionSpacing, after: label)
        }
    }

}
