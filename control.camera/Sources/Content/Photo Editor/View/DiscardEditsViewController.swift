//  VIPER Template created by Vladyslav Vdovychenko
//
//  DiscardEditsViewController.swift
//  control.camera
//

import UIKit

/// The sheet that asks before the edits are lost
final class DiscardEditsViewController: PhotoEditorSheetViewController {

    private static let buttonsTopOffset: CGFloat = 22.0

    /// Called when the sheet is gone
    var onDiscard: (() -> Void)?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setTitle("Discard edits?")

        let textLabel = makeTextLabel("The photo in your library stays as it was.")
        let buttonsStackView = UIStackView(arrangedSubviews: [
            makeButton("Discard", style: .destructive, action: onDiscard),
            makeButton("Keep Editing", style: .accent, action: nil)
        ])
        buttonsStackView.spacing = Constants.buttonsSpacing
        buttonsStackView.distribution = .fillEqually

        [textLabel, buttonsStackView].forEach(contentStackView.addArrangedSubview)
        contentStackView.setCustomSpacing(Self.buttonsTopOffset, after: textLabel)
    }

}
