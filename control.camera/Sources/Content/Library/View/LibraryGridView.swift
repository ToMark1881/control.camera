//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryGridView.swift
//  control.camera
//

import EZLayout
import UIKit

/// The panel with all the photos by days. It rises from the strip: the selected photo
/// travels between its place in the strip and its module in the grid
final class LibraryGridView: UIView {

    // MARK: - UI Elements

    /// Starts at the top of the strip while the panel is lowered
    private let clipView = UIView()
    private let layout = UICollectionViewFlowLayout()
    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
    private let travelingImageView = UIImageView()

    // MARK: - Public variables

    var onSelectPhoto: ((Int) -> Void)?
    var onSetupCell: ((LibraryGridCell, Int) -> Void)?

    var selectedIndex = 0 {
        didSet {
            updateVisibleCells()
        }
    }

    var photosCount: Int {
        return sections.reduce(0, { $0 + $1.count })
    }

    var panGestureRecognizer: UIPanGestureRecognizer {
        return collectionView.panGestureRecognizer
    }

    var isScrolledToTop: Bool {
        return collectionView.contentOffset.y <= -collectionView.contentInset.top
    }

    /// How far the panel moves between its two positions
    private(set) var travelDistance: CGFloat = 1.0
    /// How far the selected photo moves, negative when it goes up
    var photoTravelDistance: CGFloat {
        return photoFrame.minY - stripFrame.minY
    }

    // MARK: - Private variables

    private var sections: [LibraryGridSectionViewProps] = []
    /// The index of the first photo of every section
    private var sectionStarts: [Int] = []
    private var layoutWidth: CGFloat = 0.0
    private var isTraveling = false
    /// Both in the coordinates of the superview, for the raised panel
    private var stripFrame = CGRect.zero
    private var photoFrame = CGRect.zero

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

        guard bounds.width != layoutWidth else { return }

        layoutWidth = bounds.width
        layout.itemSize = Self.itemSize(for: layoutWidth, scale: traitCollection.displayScale)
        scrollToSelectedPhoto()
    }

    // MARK: - Content

    func show(_ newSections: [LibraryGridSectionViewProps]) {
        guard newSections != sections else {
            // An edited photo is replaced in place: a reload would blink
            collectionView.reconfigureItems(at: collectionView.indexPathsForVisibleItems)
            return
        }

        sections = newSections
        sectionStarts = []
        var start = 0
        sections.forEach {
            sectionStarts.append(start)
            start += $0.count
        }

        collectionView.reloadData()
    }

    func scrollToSelectedPhoto() {
        guard let indexPath = indexPath(of: selectedIndex) else { return }

        collectionView.layoutIfNeeded()
        collectionView.scrollToItem(at: indexPath, at: .centeredVertically, animated: false)
        collectionView.layoutIfNeeded()
    }

    /// nil when the photo is not on the screen
    func imageView(at index: Int) -> UIImageView? {
        let cell = indexPath(of: index).flatMap({ collectionView.cellForItem(at: $0) as? LibraryGridCell })
        return cell?.imageView
    }

    /// The selected photo while it is on the screen, else the one in the middle of the grid
    func indexToLower() -> Int {
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems

        if let indexPath = indexPath(of: selectedIndex), visibleIndexPaths.contains(indexPath) {
            return selectedIndex
        }

        let center = CGPoint(x: collectionView.bounds.midX, y: collectionView.bounds.midY)
        let distance: (IndexPath) -> CGFloat = { [collectionView] in
            guard let frame = collectionView.layoutAttributesForItem(at: $0)?.frame else { return .infinity }

            return hypot(frame.midX - center.x, frame.midY - center.y)
        }

        return visibleIndexPaths.min(by: { distance($0) < distance($1) }).map({ index(of: $0) }) ?? selectedIndex
    }

    // MARK: - Moving

    /// Puts the selected photo above its module for the time of the move
    /// - Parameter stripFrame: of the selected photo in the strip, in the coordinates of the superview
    func beginMoving(image: UIImage?, stripFrame: CGRect) {
        collectionView.setContentOffset(collectionView.contentOffset, animated: false)

        // The panel can be moved already, so its frame can not be used
        let origin = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY + Constants.contentTopOffset)
        let frame = indexPath(of: selectedIndex).flatMap({ collectionView.layoutAttributesForItem(at: $0)?.frame })

        self.stripFrame = stripFrame
        photoFrame = (frame ?? .zero).offsetBy(dx: origin.x - collectionView.contentOffset.x,
                                               dy: origin.y - collectionView.contentOffset.y)
        travelDistance = max(1.0, stripFrame.minY - origin.y)

        isTraveling = true
        travelingImageView.image = image
        travelingImageView.isHidden = false
        updateVisibleCells()
    }

    /// - Parameter progress: from 0, the panel starts at the strip, to 1.
    /// Everything depends on it linearly, so it can be animated
    func setProgress(_ progress: CGFloat) {
        let rest = 1.0 - progress
        let clipOrigin = CGPoint(x: center.x - bounds.midX,
                                 y: stripFrame.minY - travelDistance * progress)

        transform = CGAffineTransform(translationX: 0.0, y: travelDistance * rest)
        // The row of the selected photo starts exactly at the strip
        collectionView.transform = CGAffineTransform(translationX: 0.0,
                                                     y: -(photoTravelDistance + travelDistance) * rest)
        collectionView.alpha = progress

        travelingImageView.frame = CGRect(x: stripFrame.minX * rest + photoFrame.minX * progress - clipOrigin.x,
                                          y: stripFrame.minY * rest + photoFrame.minY * progress - clipOrigin.y,
                                          width: stripFrame.width * rest + photoFrame.width * progress,
                                          height: stripFrame.height * rest + photoFrame.height * progress)
    }

    func endMoving() {
        isTraveling = false

        // The marks of the module appear over the photo that has arrived
        UIView.animate(withDuration: Constants.marksDuration) {
            self.updateVisibleCells()
        } completion: { _ in
            self.travelingImageView.isHidden = !self.isTraveling
        }
    }

    // MARK: - Geometry

    /// Four modules in a row on a phone, more on a wider screen
    static func itemSize(for width: CGFloat, scale: CGFloat) -> CGSize {
        let contentWidth = width - 2.0 * Constants.horizontalInset
        let count = max(Constants.minimumColumnsCount,
                        ((contentWidth + Constants.spacing) / (Constants.itemSide + Constants.spacing)).rounded(.down))
        let side = (contentWidth - Constants.spacing * (count - 1.0)) / count
        let roundedSide = max(1.0, (side * scale).rounded(.down) / scale)

        return CGSize(width: roundedSide, height: roundedSide)
    }

}

// MARK: - UICollectionViewDataSource
extension LibraryGridView: UICollectionViewDataSource {

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return sections.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return sections[section].count
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: Constants.cellIdentifier, for: indexPath)
        (cell as? LibraryGridCell).map({ onSetupCell?($0, index(of: indexPath)) })

        return cell
    }

    func collectionView(_ collectionView: UICollectionView,
                        viewForSupplementaryElementOfKind kind: String,
                        at indexPath: IndexPath) -> UICollectionReusableView {
        let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind,
                                                                   withReuseIdentifier: Constants.headerIdentifier,
                                                                   for: indexPath)
        (view as? LibraryGridHeaderView)?.setup(with: sections[indexPath.section].title)

        return view
    }

}

// MARK: - UICollectionViewDelegate
extension LibraryGridView: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView,
                        willDisplay cell: UICollectionViewCell,
                        forItemAt indexPath: IndexPath) {
        update(cell, at: indexPath)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        onSelectPhoto?(index(of: indexPath))
    }

}

// MARK: - Private
private extension LibraryGridView {

    enum Constants {
        static let cellIdentifier = "LibraryGridCell"
        static let headerIdentifier = "LibraryGridHeaderView"

        static let cornerRadius: CGFloat = 20.0
        static let contentTopOffset: CGFloat = 16.0
        static let contentInsets = UIEdgeInsets(top: 4.0, left: 0.0, bottom: 40.0, right: 0.0)

        static let itemSide: CGFloat = 80.0
        static let spacing: CGFloat = 12.0
        static let minimumColumnsCount: CGFloat = 4.0
        static let horizontalInset: CGFloat = 18.5
        static let headerHeight: CGFloat = 29.0
        static let sectionBottomInset: CGFloat = 16.0
        static let photoCornerRadius: CGFloat = 10.0

        static let marksDuration: TimeInterval = 0.12
    }

    func index(of indexPath: IndexPath) -> Int {
        return sectionStarts[indexPath.section] + indexPath.item
    }

    func indexPath(of index: Int) -> IndexPath? {
        guard (0..<photosCount).contains(index),
              let section = sectionStarts.lastIndex(where: { $0 <= index }) else { return nil }

        return IndexPath(item: index - sectionStarts[section], section: section)
    }

    func updateVisibleCells() {
        collectionView.indexPathsForVisibleItems.forEach { indexPath in
            collectionView.cellForItem(at: indexPath).map({ update($0, at: indexPath) })
        }
    }

    func update(_ cell: UICollectionViewCell, at indexPath: IndexPath) {
        let isSelected = index(of: indexPath) == selectedIndex

        (cell as? LibraryGridCell)?.isMarkedAsSelected = isSelected
        cell.contentView.alpha = isSelected && isTraveling ? 0.0 : 1.0
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        backgroundColor = .black
        layer.cornerRadius = Constants.cornerRadius
        layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        clipView.clipsToBounds = true

        layout.minimumInteritemSpacing = Constants.spacing
        layout.minimumLineSpacing = Constants.spacing
        layout.headerReferenceSize = CGSize(width: 0.0, height: Constants.headerHeight)
        layout.sectionInset = UIEdgeInsets(top: 0.0,
                                           left: Constants.horizontalInset,
                                           bottom: Constants.sectionBottomInset,
                                           right: Constants.horizontalInset)

        collectionView.backgroundColor = .clear
        collectionView.indicatorStyle = .white
        collectionView.alwaysBounceVertical = true
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.contentInset = Constants.contentInsets
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(LibraryGridCell.self, forCellWithReuseIdentifier: Constants.cellIdentifier)
        collectionView.register(LibraryGridHeaderView.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: Constants.headerIdentifier)

        travelingImageView.isHidden = true
        travelingImageView.contentMode = .scaleAspectFill
        travelingImageView.clipsToBounds = true
        travelingImageView.cornerRadius = Constants.photoCornerRadius
    }

    func setupSubviews() {
        addSubview(clipView)
        // Under the modules: the selected one appears over it
        clipView.addSubview(travelingImageView)
        clipView.addSubview(collectionView)
    }

    func setupLayout() {
        clipView.ezl.edgesToSuperview(insets: EZEdgeInsets(top: Constants.contentTopOffset,
                                                           left: 0.0,
                                                           bottom: 0.0,
                                                           right: 0.0))
        collectionView.ezl.edgesToSuperview()
    }

}
