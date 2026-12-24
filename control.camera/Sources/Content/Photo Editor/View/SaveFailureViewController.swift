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

        setTitle("Couldn't save the photo")

        let textLabel = makeTextLabel("Your edits are still here. Check the free space on this iPhone and try again.")
        [textLabel,
         makeButton("Try Again", style: .accent, action: onRetry),
         makeButton("Back to Editing", style: .plain, action: nil)].forEach(contentStackView.addArrangedSubview)
        contentStackView.setCustomSpacing(Self.buttonsTopOffset, after: textLabel)
    }

}
