//  VIPER Template created by Vladyslav Vdovychenko
//
//  SaveFailureViewController.swift
//  control.camera
//

import UIKit

/// The sheet about a photo that could not be saved
final class SaveFailureViewController: PhotoEditorSheetViewController {

    private static let buttonsTopOffset: CGFloat = 18.0

    /// Called when the sheet is gone
    var onRetry: (() -> Void)?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setTitle(LS.Editor.saveFailedTitle)

        let textLabel = makeTextLabel(LS.Editor.saveFailedText)
        [textLabel,
         makeButton(LS.Editor.tryAgain, style: .accent, action: onRetry),
         makeButton(LS.Editor.backToEditing, style: .plain, action: nil)].forEach(contentStackView.addArrangedSubview)
        contentStackView.setCustomSpacing(Self.buttonsTopOffset, after: textLabel)
    }

}
