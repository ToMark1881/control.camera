//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorPageView.swift
//  control.camera
//

import EZLayout
import UIKit

/// The first page of the editor: the photo without controls, the strip
/// with the values is over its top and the hint is over its bottom
final class PhotoEditorPageView: UIView {

    private enum Constants {
        static let hintBottomOffset: CGFloat = -16.0
        static let hintMinimumInset: CGFloat = 8.0
    }

    var onSettingTap: ((ControlType) -> Void)?
    var onCompareChange: ((Bool) -> Void)?

    /// How far the photo is from the top of the page
    var photoTopOffset: CGFloat = 0.0 {
        didSet {
            if oldValue != photoTopOffset {
                settingsTopConstraint?.constant = photoTopOffset
            }
        }
    }

    // MARK: - UI Elements

    private let settingsView = ShootPageView()
    private let hintView = HintView()

    // MARK: - Private variables

    private var settingsTopConstraint: NSLayoutConstraint?

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setup(with props: PhotoEditorViewProps) {
        settingsView.setup(with: props.settings)
        // Hidden with the alpha: the touch that compares the photos belongs to this view
        settingsView.alpha = props.isComparing || props.settings.isEmpty ? 0.0 : 1.0

        hintView.setup(text: props.hint.text, isHighlighted: props.hint.isHighlighted)
    }

}

private extension PhotoEditorPageView {

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        settingsView.onSelect = { [weak self] type in
            self?.onSettingTap?(type)
        }
        settingsView.onFrameHold = { [weak self] _ in
            self?.onCompareChange?(true)
        }
        settingsView.onFrameHoldEnd = { [weak self] in
            self?.onCompareChange?(false)
        }
    }

    func setupSubviews() {
        addSubview(settingsView)
        addSubview(hintView)
    }

    func setupLayout() {
        settingsTopConstraint = settingsView.ezl.topToSuperview()
        settingsView.ezl.edgesToSuperview(excluding: .top)

        hintView.ezl.centerXToSuperview()
        hintView.ezl.leadingToSuperview(offset: Constants.hintMinimumInset, relation: .greaterThanOrEqual)
        hintView.ezl.bottomToSuperview(offset: Constants.hintBottomOffset)
    }

}
