//
//  ControlBoardView.swift
//  control.camera
//

import EZLayout
import UIKit

/// The controls of the camera and of the photo editor: a page of its own
/// comes first, the pages of controls follow it, the fixed dock is under them.
/// Here is everything that moves the controls around, what they do is up to the screen
final class ControlBoardView: UIView {

    private enum Constants {
        static let firstPageSection = 0
        static let controlsSection = 1
        static let columnsCount = 3
        /// The height of the pager in controls. The dock is one row more
        static let rowsCount = 5
        static let controlPagesCount = 3
        static let dockTopOffset: CGFloat = 6.0
        static let dockFadeDuration: TimeInterval = 0.2

        static let highlightDuration: TimeInterval = 1.5
        static let highlightBorderWidth: CGFloat = 2.0
        /// The corner radius drawn in the control background image, at its original size
        static let controlImageCornerRadius: CGFloat = 10.0
        static let dimmedAlpha: CGFloat = 0.18
        static let dimDuration: TimeInterval = 0.2

        static let hiddenDockScale: CGFloat = 0.85
        static let dockHidingDuration: TimeInterval = 0.25

        static let dragPressDuration: TimeInterval = 0.2
        static let dragLiftDuration: TimeInterval = 0.15
        static let dragScale: CGFloat = 1.1
        static let dragSnapshotAlpha: CGFloat = 0.9
        static let draggedControlAlpha: CGFloat = 0.2
        static let pageFlipEdgeWidth: CGFloat = 28.0
        static let pageFlipInterval: TimeInterval = 0.7
    }

    /// The indices are the ones of the arrangement
    var onControlTap: ((Int) -> Void)?
    var onControlMove: ((_ sourceIndex: Int, _ destinationIndex: Int) -> Void)?
    var onControlTrash: ((Int) -> Void)?
    /// The pages have got another size, their content is already in place
    var onResize: (() -> Void)?

    /// On the first page it stands in the dock instead of the first control
    let firstPageDockView = UIView()
    private(set) var isFirstPageDockVisible = true
    /// The screen has a button of its own there, only the trash of the arrange mode is needed
    var isShutterHidden = false

    // MARK: - UI Elements

    let pagerView = UICollectionView(frame: .zero, collectionViewLayout: AlignedCollectionViewFlowLayout())
    let dockView = UICollectionView(frame: .zero, collectionViewLayout: AlignedCollectionViewFlowLayout())
    private let pageControl = UIPageControl()
    private let firstPageView: UIView

    // MARK: - Private variables

    private let pagerDataSource = CollectionViewDataSource()
    private let dockDataSource = CollectionViewDataSource()

    /// The controls take the bottom rows of a page
    private let controlRowsCount: Int

    private var isArrangeModeActive = false
    private var isDockHidden = false

    /// The slot to highlight once the pager has scrolled to its page
    private var pendingHighlightIndex: Int?

    /// The controls that gave way to the one that is being turned
    private var dimmedViews = [UIView]()

    /// The pager size the current page offset is set for
    private var pagerSize = CGSize.zero

    private lazy var arrangeTapRecognizer = UITapGestureRecognizer(target: self,
                                                                   action: #selector(didTapInArrangeMode))
    private lazy var arrangeDragRecognizer = UILongPressGestureRecognizer(target: self,
                                                                          action: #selector(didDragInArrangeMode))
    private var draggedIndexPath: IndexPath?
    private var dragSnapshotView: UIView?
    private weak var draggedControlView: UIView?
    private var pageFlipTimer: Timer?
    private var pageFlipDirection = 0

    /// The dock cell of the shutter: it is the trash in the arrange mode
    private var shutterCell: ShutterButtonCollectionViewCell? {
        return dockView.visibleCells.compactMap({ $0 as? ShutterButtonCollectionViewCell }).first
    }

    // MARK: - Lifecycle

    init(firstPageView: UIView, controlRowsCount: Int = Constants.rowsCount) {
        self.firstPageView = firstPageView
        self.controlRowsCount = controlRowsCount
        super.init(frame: .zero)

        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        updatePagerSizeIfNeeded()
    }

    func setup(with sections: [CollectionSectionModel]) {
        // The cell clips its content: without the inset the scrim of the page
        // reaches the top of the tallest camera frame
        let firstPageViewModel = ControlContainerCellViewModel(embeddedView: firstPageView, inset: 0.0)
        pagerDataSource.update(with: [CollectionSectionModel(with: [firstPageViewModel])] + sections)

        pagerView.reloadData()
    }

    func setupDock(with sections: [CollectionSectionModel]) {
        dockDataSource.update(with: sections)

        dockView.reloadData()
        // The fresh first cell has to give its place to the view of the first page again
        dockView.layoutIfNeeded()
        shutterCell?.shutterButton.alpha = isShutterHidden ? 0.0 : 1.0
        updateFirstPageDock(animated: false)
    }

    /// Scrolls to the page of the slot and highlights the slot
    func showControl(at index: Int) {
        let page = index / (Constants.columnsCount * controlRowsCount) + 1
        let offset = CGPoint(x: CGFloat(page) * pagerView.frame.width, y: 0)

        pendingHighlightIndex = index

        if pagerView.contentOffset == offset {
            highlightPendingControl()
        } else {
            pagerView.setContentOffset(offset, animated: true)
        }
    }

    func setArrangeMode(active: Bool) {
        isArrangeModeActive = active
        updateFirstPageDock(animated: true)
        arrangeTapRecognizer.isEnabled = active
        arrangeDragRecognizer.isEnabled = active
        shutterCell?.setTrashMode(active: active)
    }

    /// The other controls fade, so the change can be seen on the frame
    func setAdjusting(_ isAdjusting: Bool, controlView: UIView) {
        let previousViews = dimmedViews

        dimmedViews = isAdjusting
            ? pagerView.visibleCells.map({ $0.contentView }).filter({ !controlView.isDescendant(of: $0) })
            : []

        UIView.animate(withDuration: Constants.dimDuration,
                       delay: 0.0,
                       options: [.beginFromCurrentState, .allowUserInteraction]) {
            previousViews.forEach({ $0.alpha = 1.0 })
            self.dimmedViews.forEach({ $0.alpha = Constants.dimmedAlpha })
        }
    }

    /// The expanded preset wheel takes the place of the dock controls
    func setDock(hidden: Bool) {
        isDockHidden = hidden

        UIView.animate(withDuration: Constants.dockHidingDuration,
                       delay: 0.0,
                       options: [.beginFromCurrentState, .curveEaseOut]) {
            self.dockView.alpha = hidden ? 0.0 : 1.0
            self.firstPageDockView.alpha = hidden || !self.isFirstPageDockVisible ? 0.0 : 1.0
            self.dockView.transform = hidden
                ? CGAffineTransform(scaleX: Constants.hiddenDockScale, y: Constants.hiddenDockScale)
                : .identity
        }
    }

    /// The frame of a control over another view. While the pager moves it is the
    /// place where the control comes to rest, so what depends on it does not flicker
    func restingFrame(of controlView: UIView, in targetView: UIView) -> CGRect {
        var frame = controlView.convert(controlView.bounds, to: targetView)

        if controlView.isDescendant(of: pagerView) {
            let pageOffset = controlView.convert(controlView.bounds, to: pagerView).minX
                .truncatingRemainder(dividingBy: pagerView.bounds.width)

            frame.origin.x = targetView.convert(pagerView.frame.origin, from: self).x + pageOffset
        }

        return frame
    }

}

// MARK: - UICollectionViewDelegateFlowLayout
extension ControlBoardView: UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let width = collectionView.frame.width / CGFloat(Constants.columnsCount)

        if collectionView === dockView {
            return CGSize(width: width, height: collectionView.frame.height)
        }

        if indexPath.section == Constants.firstPageSection {
            return collectionView.frame.size
        }

        return CGSize(width: width, height: collectionView.frame.height / CGFloat(Constants.rowsCount))
    }

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        let freeRowsCount = Constants.rowsCount - controlRowsCount

        guard collectionView === pagerView, section == Constants.controlsSection, freeRowsCount > 0 else {
            return .zero
        }

        // Rounded down: a fraction of a point less for the rows sends the last one to the next column
        let rowHeight = collectionView.frame.height / CGFloat(Constants.rowsCount)

        return UIEdgeInsets(top: floor(rowHeight * CGFloat(freeRowsCount)), left: 0.0, bottom: 0.0, right: 0.0)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        // While the pager is being resized its offset does not match the page yet
        guard scrollView === pagerView, scrollView.bounds.size == pagerSize else { return }

        let width = scrollView.frame.width

        pageControl.currentPage = Int(scrollView.contentOffset.x + width / 2.0) / Int(width)
        updateFirstPageDock(animated: true)
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        guard scrollView === pagerView else { return }

        highlightPendingControl()
    }

}

// MARK: - Pages
private extension ControlBoardView {

    /// Folding the device or moving the system bar resizes the pager:
    /// the offset of the current page has to follow the new width
    func updatePagerSizeIfNeeded() {
        guard pagerView.bounds.size != pagerSize else { return }

        let page = pageControl.currentPage
        pagerSize = pagerView.bounds.size

        pagerView.layoutIfNeeded()
        pagerView.contentOffset = CGPoint(x: CGFloat(page) * pagerSize.width, y: 0)
        onResize?()
    }

    /// An active arrange mode keeps its control in the dock: it is the only way out of the mode
    func updateFirstPageDock(animated: Bool) {
        let isVisible = pageControl.currentPage == Constants.firstPageSection && !isArrangeModeActive
        let firstCell = dockView.cellForItem(at: IndexPath(item: 0, section: 0))

        // A reloaded dock comes with a fresh cell, so its state is checked as well
        guard isVisible != isFirstPageDockVisible || firstCell?.isHidden != isVisible else { return }

        isFirstPageDockVisible = isVisible
        firstCell?.isHidden = isVisible

        UIView.animate(withDuration: animated ? Constants.dockFadeDuration : 0.0) {
            self.firstPageDockView.alpha = isVisible && !self.isDockHidden ? 1.0 : 0.0
        }
    }

    /// Shows where the requested control is
    func highlightPendingControl() {
        guard let index = pendingHighlightIndex else { return }

        pendingHighlightIndex = nil

        let indexPath = IndexPath(item: index, section: Constants.controlsSection)

        // The grey frame is a part of the square background image, which is the
        // first image of every control, so the border goes right on it
        guard let embeddedView = pagerView.cellForItem(at: indexPath)?.contentView.subviews.first,
              let controlView = embeddedView.subviews.first,
              let frameView = controlView.subviews.lazy.compactMap({ $0 as? UIImageView }).first,
              let imageWidth = frameView.image?.size.width else {
            return
        }

        embeddedView.layoutIfNeeded()

        let imageScale = frameView.bounds.width / imageWidth
        frameView.layer.cornerRadius = Constants.controlImageCornerRadius * imageScale
        frameView.layer.borderColor = UIColor.Control.yellow.cgColor

        let fade = CABasicAnimation(keyPath: "borderWidth")
        fade.fromValue = Constants.highlightBorderWidth
        fade.toValue = 0.0
        fade.duration = Constants.highlightDuration
        fade.timingFunction = CAMediaTimingFunction(name: .easeIn)

        frameView.layer.add(fade, forKey: "highlight")
    }

}

// MARK: - Arrange mode gestures
private extension ControlBoardView {

    /// A disabled control turns the interaction off for its whole view, the
    /// arrange button included, so its taps fall through to the grid.
    /// Enabled controls keep handling the tap with their own button
    @objc func didTapInArrangeMode(_ recognizer: UITapGestureRecognizer) {
        guard let indexPath = pagerView.indexPathForItem(at: recognizer.location(in: pagerView)),
              indexPath.section == Constants.controlsSection else {
            return
        }

        TapticEngineGenerator.generateFeedback(.light)
        onControlTap?(indexPath.item)
    }

    @objc func didDragInArrangeMode(_ recognizer: UILongPressGestureRecognizer) {
        let location = recognizer.location(in: self)

        switch recognizer.state {
        case .began:
            beginDrag(at: location)
        case .changed:
            guard draggedIndexPath != nil else { return }

            dragSnapshotView?.center = location
            shutterCell?.setTrashHighlighted(isOverTrash(location))
            updatePageFlip(at: location)
        case .ended:
            endDrag(at: location)
        default:
            endDrag(at: nil)
        }
    }

    func beginDrag(at location: CGPoint) {
        guard let indexPath = pagerView.indexPathForItem(at: convert(location, to: pagerView)),
              indexPath.section == Constants.controlsSection,
              let cell = pagerView.cellForItem(at: indexPath),
              let snapshotView = cell.snapshotView(afterScreenUpdates: false) else {
            return
        }

        TapticEngineGenerator.generateFeedback(.medium)

        draggedIndexPath = indexPath
        dragSnapshotView = snapshotView
        // The embedded control view belongs to the view model, so dimming
        // it does not leak into a reused cell after a page flip
        draggedControlView = cell.contentView.subviews.first

        snapshotView.frame = cell.convert(cell.bounds, to: self)
        addSubview(snapshotView)

        UIView.animate(withDuration: Constants.dragLiftDuration) {
            snapshotView.center = location
            snapshotView.transform = CGAffineTransform(scaleX: Constants.dragScale, y: Constants.dragScale)
            snapshotView.alpha = Constants.dragSnapshotAlpha
            self.draggedControlView?.alpha = Constants.draggedControlAlpha
        }
    }

    /// - Parameter location: the drop point, nil when the drag was cancelled
    func endDrag(at location: CGPoint?) {
        guard let sourceIndexPath = draggedIndexPath else { return }

        let snapshotView = dragSnapshotView
        draggedIndexPath = nil
        dragSnapshotView = nil
        draggedControlView?.alpha = 1.0
        draggedControlView = nil
        updatePageFlip(at: nil)
        shutterCell?.setTrashHighlighted(false)

        UIView.animate(withDuration: Constants.dragLiftDuration, animations: {
            snapshotView?.alpha = 0.0
        }, completion: { _ in
            snapshotView?.removeFromSuperview()
        })

        guard let location = location else { return }

        if isOverTrash(location) {
            TapticEngineGenerator.generateFeedback(.medium)
            onControlTrash?(sourceIndexPath.item)
        } else if let indexPath = pagerView.indexPathForItem(at: convert(location, to: pagerView)),
                  indexPath.section == Constants.controlsSection,
                  indexPath != sourceIndexPath {
            TapticEngineGenerator.generateFeedback(.light)
            onControlMove?(sourceIndexPath.item, indexPath.item)
        }
    }

    func isOverTrash(_ location: CGPoint) -> Bool {
        guard let shutterCell = shutterCell else { return false }

        return shutterCell.convert(shutterCell.bounds, to: self).contains(location)
    }

    /// Holding a dragged control at a side edge turns the pages
    func updatePageFlip(at location: CGPoint?) {
        var direction = 0

        if let location = location {
            if location.x < pagerView.frame.minX + Constants.pageFlipEdgeWidth {
                direction = -1
            } else if location.x > pagerView.frame.maxX - Constants.pageFlipEdgeWidth {
                direction = 1
            }
        }

        guard direction != pageFlipDirection else { return }

        pageFlipDirection = direction
        pageFlipTimer?.invalidate()
        pageFlipTimer = nil

        guard direction != 0 else { return }

        pageFlipTimer = Timer.scheduledTimer(withTimeInterval: Constants.pageFlipInterval,
                                             repeats: true) { [weak self] _ in
            self?.flipPage(by: direction)
        }
    }

    func flipPage(by direction: Int) {
        let page = pageControl.currentPage + direction

        // The first page has no slots to drop a control into
        guard (1..<pageControl.numberOfPages).contains(page) else { return }

        TapticEngineGenerator.generateFeedback(.light)
        pagerView.setContentOffset(CGPoint(x: CGFloat(page) * pagerView.frame.width, y: 0), animated: true)
    }

}

// MARK: - Setup
private extension ControlBoardView {

    func setupAppearance() {
        pageControl.numberOfPages = Constants.controlPagesCount + 1

        pagerView.isPagingEnabled = true
        pagerView.showsHorizontalScrollIndicator = false
        pagerView.showsVerticalScrollIndicator = false
        pagerView.clipsToBounds = false
        pagerView.dataSource = pagerDataSource

        dockView.isScrollEnabled = false
        dockView.dataSource = dockDataSource

        for collectionView in [pagerView, dockView] {
            collectionView.backgroundColor = .clear
            collectionView.delegate = self

            let layout = collectionView.collectionViewLayout as? AlignedCollectionViewFlowLayout
            layout?.horizontalAlignment = .justified
            layout?.scrollDirection = .horizontal
            layout?.minimumLineSpacing = 0.0
            layout?.minimumInteritemSpacing = 0.0

            ControlContainerCollectionViewCell.registerFor(collectionView: collectionView)
            ShutterButtonCollectionViewCell.registerFor(collectionView: collectionView)
        }

        arrangeTapRecognizer.isEnabled = false
        pagerView.addGestureRecognizer(arrangeTapRecognizer)

        arrangeDragRecognizer.minimumPressDuration = Constants.dragPressDuration
        arrangeDragRecognizer.isEnabled = false
        pagerView.addGestureRecognizer(arrangeDragRecognizer)
    }

    func setupSubviews() {
        addSubview(pagerView)
        addSubview(pageControl)
        addSubview(dockView)
        addSubview(firstPageDockView)
    }

    func setupLayout() {
        pagerView.ezl.edgesToSuperview(excluding: .bottom)

        // The page indicator sits between the grid and the dock
        pageControl.ezl.topToBottom(of: pagerView)
        pageControl.ezl.centerX(to: pagerView)

        dockView.ezl.topToBottom(of: pageControl, offset: Constants.dockTopOffset)
        dockView.ezl.edgesToSuperview(excluding: .top)
        // One row of the same height as the rows of the grid
        dockView.ezl.height(to: pagerView, multiplier: 1.0 / CGFloat(Constants.rowsCount))

        firstPageDockView.ezl.top(to: dockView)
        firstPageDockView.ezl.bottom(to: dockView)
        firstPageDockView.ezl.leading(to: dockView)
        firstPageDockView.ezl.width(to: dockView, multiplier: 1.0 / CGFloat(Constants.columnsCount))
    }

}
