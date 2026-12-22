//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryPhotoCell.swift
//  control.camera
//

import AVFoundation
import UIKit

/// A page with the whole photo or a cropped thumbnail
class LibraryPhotoCell: UICollectionViewCell {

    enum Style {
        case page
        case thumbnail
        case gridModule
    }

    // MARK: - UI Elements

    let imageView = UIImageView()

    // MARK: - Private variables

    private var style = Style.thumbnail
    private var cancelRequest: (() -> Void)?
    /// A canceled request can still answer
    private var requestNumber = 0

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layoutImageView()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        cancelImageRequest()
        imageView.image = nil
    }

    /// Keeps the image the cell has until the new one comes
    /// - Parameter request: starts loading, returns what cancels it
    func setup(style: Style,
               description: String?,
               request: (@escaping (UIImage) -> Void) -> (() -> Void)) {
        self.style = style
        imageView.layer.cornerRadius = style == .thumbnail ? Constants.thumbnailCornerRadius : Constants.cornerRadius
        accessibilityLabel = description

        cancelImageRequest()
        let number = requestNumber
        cancelRequest = request { [weak self] image in
            guard let self = self, self.requestNumber == number else { return }

            self.imageView.image = image
            self.layoutImageView()
        }
    }

}

// MARK: - Private
private extension LibraryPhotoCell {

    enum Constants {
        static let cornerRadius: CGFloat = 10.0
        static let thumbnailCornerRadius: CGFloat = 8.0
        static let placeholderAlpha: CGFloat = 0.1
    }

    func commonInit() {
        isAccessibilityElement = true
        accessibilityTraits = .image

        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.backgroundColor = UIColor.white.withAlphaComponent(Constants.placeholderAlpha)
        contentView.addSubview(imageView)
    }

    /// The size of a page depends on the proportions of its photo,
    /// so the frame is calculated instead of being constrained
    func layoutImageView() {
        switch style {
        case .page:
            let bounds = contentView.bounds.inset(by: LibraryViewController.pageInsets)
            imageView.frame = imageView.image.map({ AVMakeRect(aspectRatio: $0.size, insideRect: bounds) }) ?? .zero
        case .thumbnail, .gridModule:
            imageView.frame = contentView.bounds
        }
    }

    func cancelImageRequest() {
        requestNumber += 1
        cancelRequest?()
        cancelRequest = nil
    }

}
