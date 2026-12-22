//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryStripLayout.swift
//  control.camera
//

import UIKit

/// One row of equal thumbnails, the selected one can be wider. A photo is
/// centered when the offset is its index multiplied by the pitch
final class LibraryStripLayout: UICollectionViewLayout {

    enum Constants {
        static let itemSize = CGSize(width: 44.0, height: 56.0)
        static let selectedWidth: CGFloat = 72.0
        static let pitch: CGFloat = 48.0
        /// How far the wide thumbnail pushes its neighbours
        static let selectedShift: CGFloat = 26.0
    }

    /// nil while the strip is moving: all the thumbnails are equal
    var expandedIndex: Int? {
        didSet {
            if expandedIndex != oldValue {
                invalidateLayout()
            }
        }
    }

    private var itemsCount = 0

    override var collectionViewContentSize: CGSize {
        guard let collectionView = collectionView, itemsCount > 0 else { return .zero }

        return CGSize(width: CGFloat(itemsCount - 1) * Constants.pitch + collectionView.bounds.width,
                      height: collectionView.bounds.height)
    }

    override func prepare() {
        super.prepare()

        guard let collectionView = collectionView, collectionView.numberOfSections > 0 else {
            itemsCount = 0
            return
        }

        itemsCount = collectionView.numberOfItems(inSection: 0)
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        return newBounds.size != collectionView?.bounds.size
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        return Self.indexes(in: rect, itemsCount: itemsCount, width: collectionView?.bounds.width ?? 0.0)
            .compactMap({ layoutAttributesForItem(at: IndexPath(item: $0, section: 0)) })
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        guard let collectionView = collectionView else { return nil }

        let attributes = UICollectionViewLayoutAttributes(forCellWith: indexPath)
        attributes.frame = Self.frame(at: indexPath.item,
                                      expandedIndex: expandedIndex,
                                      width: collectionView.bounds.width)
        return attributes
    }

    override func targetContentOffset(forProposedContentOffset proposedContentOffset: CGPoint,
                                      withScrollingVelocity velocity: CGPoint) -> CGPoint {
        let index = (proposedContentOffset.x / Constants.pitch).rounded()
        let lastIndex = CGFloat(max(0, itemsCount - 1))

        return CGPoint(x: max(0.0, min(lastIndex, index)) * Constants.pitch, y: proposedContentOffset.y)
    }

    // MARK: - Geometry

    /// - Parameter width: of the visible part of the strip
    static func frame(at index: Int, expandedIndex: Int?, width: CGFloat) -> CGRect {
        var center = width / 2.0 + CGFloat(index) * Constants.pitch
        var itemWidth = Constants.itemSize.width

        if let expandedIndex = expandedIndex {
            if index == expandedIndex {
                itemWidth = Constants.selectedWidth
            } else {
                center += index < expandedIndex ? -Constants.selectedShift : Constants.selectedShift
            }
        }

        return CGRect(x: center - itemWidth / 2.0, y: 0.0, width: itemWidth, height: Constants.itemSize.height)
    }

    /// Counted, not searched for: a library can have tens of thousands of photos
    static func indexes(in rect: CGRect, itemsCount: Int, width: CGFloat) -> Range<Int> {
        guard itemsCount > 0, !rect.isEmpty else { return 0..<0 }

        let reach = Constants.selectedWidth / 2.0 + Constants.selectedShift
        let first = ((rect.minX - reach - width / 2.0) / Constants.pitch).rounded(.down)
        let last = ((rect.maxX + reach - width / 2.0) / Constants.pitch).rounded(.up)
        let lowerBound = Int(max(0.0, min(CGFloat(itemsCount), first)))
        let upperBound = Int(max(CGFloat(lowerBound), min(CGFloat(itemsCount), last + 1.0)))

        return lowerBound..<upperBound
    }

}
