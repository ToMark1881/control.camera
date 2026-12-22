//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryGridCell.swift
//  control.camera
//

import EZLayout
import UIKit

/// A module of the grid: the photo with its marks
final class LibraryGridCell: LibraryPhotoCell {

    // MARK: - UI Elements

    private let controlMarkView = UIView()
    private let wordmarkImageView = UIImageView(image: UIImage(named: "Wordmark"))
    private let rawMarkView = UIView()
    private let rawLabel = UILabel()
    private let selectionView = UIView()
    /// Separates the frame from a photo of the same color
    private let selectionShadeView = UIView()

    var isMarkedAsSelected = false {
        didSet {
            selectionView.isHidden = !isMarkedAsSelected
            accessibilityTraits = isMarkedAsSelected ? [.image, .button, .selected] : [.image, .button]
        }
    }

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    func setup(with marks: LibraryPhotoMarks) {
        controlMarkView.isHidden = !marks.isShotWithControl
        rawMarkView.isHidden = !marks.isRAW
    }

}

// MARK: - Private
private extension LibraryGridCell {

    enum Constants {
        static let markOffset: CGFloat = 5.0
        static let controlMarkSize = CGSize(width: 46.0, height: 14.0)
        static let controlMarkCornerRadius: CGFloat = 7.0
        static let wordmarkSize = CGSize(width: 38.0, height: 4.7)
        static let rawMarkInsets = EZEdgeInsets(top: 1.0, left: 4.0, bottom: 1.0, right: 4.0)
        static let rawMarkCornerRadius: CGFloat = 4.0
        static let rawFontSize: CGFloat = 10.0
        static let markBackgroundAlpha: CGFloat = 0.6

        static let cornerRadius: CGFloat = 10.0
        static let selectionWidth: CGFloat = 2.0
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        [controlMarkView, rawMarkView].forEach({
            $0.backgroundColor = UIColor.black.withAlphaComponent(Constants.markBackgroundAlpha)
        })
        controlMarkView.cornerRadius = Constants.controlMarkCornerRadius
        wordmarkImageView.tintColor = .white
        rawMarkView.cornerRadius = Constants.rawMarkCornerRadius
        rawLabel.text = "RAW"
        rawLabel.font = .touchSans(weight: .bold, size: Constants.rawFontSize)
        rawLabel.textColor = .white

        selectionView.cornerRadius = Constants.cornerRadius
        selectionView.borderWidth = Constants.selectionWidth
        selectionView.borderColor = UIColor.Control.yellow
        selectionShadeView.cornerRadius = Constants.cornerRadius - Constants.selectionWidth
        selectionShadeView.borderWidth = Constants.selectionWidth
        selectionShadeView.borderColor = UIColor.black.withAlphaComponent(Constants.markBackgroundAlpha)

        isMarkedAsSelected = false
    }

    func setupSubviews() {
        contentView.addSubview(controlMarkView)
        controlMarkView.addSubview(wordmarkImageView)
        contentView.addSubview(rawMarkView)
        rawMarkView.addSubview(rawLabel)
        contentView.addSubview(selectionView)
        selectionView.addSubview(selectionShadeView)
    }

    /// The marks stand in the opposite corners, so they never overlap
    func setupLayout() {
        controlMarkView.ezl.trailingToSuperview(offset: Constants.markOffset)
        controlMarkView.ezl.bottomToSuperview(offset: -Constants.markOffset)
        controlMarkView.ezl.size(Constants.controlMarkSize)
        wordmarkImageView.ezl.centerInSuperview()
        wordmarkImageView.ezl.size(Constants.wordmarkSize)

        rawMarkView.ezl.leadingToSuperview(offset: Constants.markOffset)
        rawMarkView.ezl.topToSuperview(offset: Constants.markOffset)
        rawLabel.ezl.edgesToSuperview(insets: Constants.rawMarkInsets)

        selectionView.ezl.edgesToSuperview()
        selectionShadeView.ezl.edgesToSuperview(insets: .uniform(Constants.selectionWidth))
    }

}
