//  VIPER Template created by Vladyslav Vdovychenko
//  
//  MainCameraViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import EZLayout
import UIKit

class MainCameraViewController: BaseViewController {
    
    // MARK: - Injected
    
    var output: MainCameraViewOutputProtocol!
    var dataSource: CollectionViewDataSource!
    var dockDataSource: CollectionViewDataSource!

    let pageControl = UIPageControl()
    let cameraContainerContainer = UIView()
    var cameraContainerView = CameraContainerView()
    let collectionView = UICollectionView(frame: .zero,
                                          collectionViewLayout: AlignedCollectionViewFlowLayout())
    let dockCollectionView = UICollectionView(frame: .zero,
                                              collectionViewLayout: AlignedCollectionViewFlowLayout())
    
    private let presetWheelView = PresetWheelView()
    private let shootPageView = ShootPageView()
    private let lastPhotoContainerView = UIView()
    private let lastPhotoButton = UIButton()

    private enum MessageConstants {
        static let topOffset: CGFloat = 4.0
        static let horizontalInset: CGFloat = 18.5
    }

    private enum LastPhotoConstants {
        static let verticalInset: CGFloat = 14.0
        static let cornerRadius: CGFloat = 10.0
        static let borderWidth: CGFloat = 1.0
        static let borderAlpha: CGFloat = 0.2
        static let fadeDuration: TimeInterval = 0.2
    }

    /// The last photo is in the dock instead of the arrange control
    private var isShootDockVisible = true
    private var isArrangeModeActive = false

    /// The Shoot page is the first page of the pager, the arranged
    /// controls follow it
    private enum PagerConstants {
        static let shootSection = 0
        static let controlsSection = 1
        static let controlPagesCount = 3
        static let controlsPerPage = 3 * 5
        static let highlightDuration: TimeInterval = 1.5
        static let dimmedAlpha: CGFloat = 0.18
        static let dimDuration: TimeInterval = 0.2
        static let highlightBorderWidth: CGFloat = 2.0
        /// The corner radius drawn in the control background image, at its original size
        static let controlImageCornerRadius: CGFloat = 10.0
    }

    /// The grid slot to highlight once the pager has scrolled to its page
    private var pendingHighlightIndex: Int?

    /// The controls that gave way to the one that is being turned
    private var dimmedViews = [UIView]()

    /// The pager size the current page offset is set for
    private var pagerSize = CGSize.zero

    /// The focus indicator in fractions of the camera frame: the frame resizes with the screen
    private var focusIndicator: (unitPoint: CGPoint, isLocked: Bool)?

    var cameraContainerAspectRatioConstraint: NSLayoutConstraint!

    /// A wheel drag at the bottom edge must not start a system gesture
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        return presetWheelView.isExpanded ? .bottom : []
    }

    // MARK: - Arrange mode

    private enum ArrangeConstants {
        static let dragPressDuration: TimeInterval = 0.2
        static let pageFlipEdgeWidth: CGFloat = 28.0
        static let pageFlipInterval: TimeInterval = 0.7
    }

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
        return dockCollectionView.visibleCells.compactMap({ $0 as? ShutterButtonCollectionViewCell }).first
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupLayout()
        setupUI()
        
        output.onViewDidLoad()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        updatePagerSizeIfNeeded()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        output.onViewWillAppear()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        output.onViewDidAppear()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        output.onViewWillDisappear()
    }
    
    override func applicationDidEnterBackground() {
        super.applicationDidEnterBackground()
        output.onApplicationDidEnterBackground()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        output.onViewDidDisappear()
    }
}

extension MainCameraViewController: UICollectionViewDelegate { 
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        // While the pager is being resized its offset does not match the page yet
        guard scrollView === collectionView, scrollView.bounds.size == pagerSize else { return }

        let offSet = scrollView.contentOffset.x
        let width = scrollView.frame.width
        let horizontalCenter = width / 2

        pageControl.currentPage = Int(offSet + horizontalCenter) / Int(width)
        updateShootDock(animated: true)
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        guard scrollView === collectionView else { return }

        highlightPendingControl()
    }
    
}

extension MainCameraViewController: UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let sizeByWidth = collectionView.frame.size.width / 3.0
        
        if collectionView === dockCollectionView {
            return .init(width: sizeByWidth, height: collectionView.frame.size.height)
        }

        if indexPath.section == PagerConstants.shootSection {
            return collectionView.frame.size
        }

        let sizeByHeight = collectionView.frame.size.height / 5.0

        return .init(width: sizeByWidth, height: sizeByHeight)
    }
    
}

extension MainCameraViewController: MainCameraViewInputProtocol {

    var libraryOrigin: LibraryOrigin? {
        guard isShootDockVisible, let image = lastPhotoButton.image(for: .normal) else { return nil }

        return LibraryOrigin(frame: lastPhotoButton.convert(lastPhotoButton.bounds, to: nil), image: image)
    }

    func setup(with sections: [CollectionSectionModel]) {
        // The cell clips its content: without the inset the scrim of the page
        // reaches the top of the tallest camera frame
        let shootViewModel = ControlContainerCellViewModel(embeddedView: shootPageView, inset: 0.0)
        dataSource.update(with: [CollectionSectionModel(with: [shootViewModel])] + sections)

        collectionView.reloadData()
    }

    func setupDock(with sections: [CollectionSectionModel]) {
        dockDataSource.update(with: sections)

        dockCollectionView.reloadData()
        // The fresh arrange cell has to give its place to the last photo again
        dockCollectionView.layoutIfNeeded()
        updateShootDock(animated: false)
    }
    
    func setCaptureAnimation(active: Bool) {
        cameraContainerView.setCaptureAnimation(active: active)
    }

    func setupPresetWheel(with props: PresetWheelViewProps) {
        presetWheelView.setup(with: props)
    }

    func setupShootSettings(with props: [ShootSettingViewProps]) {
        shootPageView.setup(with: props)
    }

    func showControl(at index: Int) {
        let page = index / PagerConstants.controlsPerPage + 1
        let offset = CGPoint(x: CGFloat(page) * collectionView.frame.width, y: 0)

        pendingHighlightIndex = index

        if collectionView.contentOffset == offset {
            highlightPendingControl()
        } else {
            collectionView.setContentOffset(offset, animated: true)
        }
    }

    func setFocusIndicator(at point: CGPoint?, isLocked: Bool) {
        let frameSize = cameraContainerView.bounds.size

        focusIndicator = point.map {
            (CGPoint(x: $0.x / frameSize.width, y: $0.y / frameSize.height), isLocked)
        }
        placeFocusIndicator()
    }

    func setLastPhoto(_ image: UIImage?) {
        lastPhotoButton.setImage(image, for: .normal)
    }

    func showMessage(_ text: String) {
        let messageView = MessageView(text: text)

        view.addSubview(messageView)
        messageView.ezl.topToSuperview(offset: MessageConstants.topOffset, usingSafeArea: true)
        messageView.ezl.horizontalToSuperview(insets: .horizontal(MessageConstants.horizontalInset))
        messageView.showAndRemove()
    }

    func setArrangeMode(active: Bool) {
        isArrangeModeActive = active
        updateShootDock(animated: true)
        arrangeTapRecognizer.isEnabled = active
        arrangeDragRecognizer.isEnabled = active
        shutterCell?.setTrashMode(active: active)
    }
    
}

extension MainCameraViewController: CameraViewConfiguration {
    
    func setupCameraLayer(_ layer: CALayer) {
        cameraContainerView.layer.addSublayer(layer)
        cameraContainerView.cameraLayer = layer
        layer.frame = cameraContainerView.layer.frame
        
        output.didSetupCameraLayer()
    }
    
    func setCameraLayer(hidden: Bool) {
        cameraContainerView.isHidden = hidden
    }
    
    func showControlContainer(_ isActive: Bool) {
        UIView.animate(withDuration: 0.25) {
            self.collectionView.alpha = isActive ? 1.0 : 0.1
        }
    }
    
    func updateControlsBacking(with lumaMap: PreviewLumaMap) {
        let cameraSize = cameraContainerView.bounds.size

        guard cameraSize.width > 0.0, cameraSize.height > 0.0 else { return }

        children
            .compactMap({ $0 as? BaseSwitchControlViewController })
            .filter({ $0.view.window != nil })
            .forEach { control in
                let frame = restingCameraFrame(of: control.view)
                let unitRect = CGRect(x: frame.minX / cameraSize.width,
                                      y: frame.minY / cameraSize.height,
                                      width: frame.width / cameraSize.width,
                                      height: frame.height / cameraSize.height)

                control.setBacking(alpha: lumaMap.backingAlpha(in: unitRect))
            }
    }
    
}

// MARK: - Controls backing
private extension MainCameraViewController {

    /// The frame of a control over the camera. While the pager moves it is the
    /// place where the control comes to rest, so the backing does not flicker
    func restingCameraFrame(of controlView: UIView) -> CGRect {
        var frame = controlView.convert(controlView.bounds, to: cameraContainerView)

        if controlView.isDescendant(of: collectionView) {
            let pageOffset = controlView.convert(controlView.bounds, to: collectionView).minX
                .truncatingRemainder(dividingBy: collectionView.bounds.width)
            let pageOrigin = cameraContainerView.convert(collectionView.frame.origin, from: view)

            frame.origin.x = pageOrigin.x + pageOffset
        }

        return frame
    }

}

// MARK: - Control adjusting
extension MainCameraViewController: SwitchControlContainer {

    /// The other controls fade, so the change can be seen on the frame
    func setAdjusting(_ isAdjusting: Bool, controlView: UIView) {
        let previousViews = dimmedViews

        dimmedViews = isAdjusting
            ? collectionView.visibleCells.map({ $0.contentView }).filter({ !controlView.isDescendant(of: $0) })
            : []

        UIView.animate(withDuration: PagerConstants.dimDuration,
                       delay: 0.0,
                       options: [.beginFromCurrentState, .allowUserInteraction]) {
            previousViews.forEach({ $0.alpha = 1.0 })
            self.dimmedViews.forEach({ $0.alpha = PagerConstants.dimmedAlpha })
        }
    }

}

private extension MainCameraViewController {
    
    func setupLayout() {
        view.addSubview(cameraContainerContainer)
        cameraContainerContainer.ezl.edgesToSuperview(excluding: .bottom, usingSafeArea: true)
        cameraContainerContainer.ezl.bottomToSuperview(offset: -32, usingSafeArea: true)
        
        cameraContainerContainer.addSubview(cameraContainerView)
        cameraContainerView.ezl.centerXToSuperview()
        cameraContainerView.ezl.centerYToSuperview()
        cameraContainerView.ezl.widthToSuperview(priority: .defaultLow)
        cameraContainerView.ezl.heightToSuperview(priority: .defaultLow)
        cameraContainerView.ezl.topToSuperview(relation: .greaterThanOrEqual)
        cameraContainerView.ezl.leadingToSuperview(relation: .greaterThanOrEqual)
        cameraContainerView.ezl.trailingToSuperview(relation: .lessThanOrEqual)
        cameraContainerView.ezl.bottomToSuperview(relation: .lessThanOrEqual)
        cameraContainerAspectRatioConstraint = cameraContainerView.ezl.aspectRatio(1.0)

        view.addSubview(collectionView)
        collectionView.ezl.edgesToSuperview(excluding: .bottom, usingSafeArea: true)

        // The page indicator sits between the grid and the dock
        view.addSubview(pageControl)
        pageControl.ezl.topToBottom(of: collectionView)
        pageControl.ezl.centerX(to: collectionView)

        view.addSubview(dockCollectionView)
        dockCollectionView.ezl.topToBottom(of: pageControl, offset: 6)
        dockCollectionView.ezl.leadingToSuperview(usingSafeArea: true)
        dockCollectionView.ezl.trailingToSuperview(usingSafeArea: true)
        dockCollectionView.ezl.bottomToSuperview(usingSafeArea: true)
        // The dock is one row of the same height as the five grid rows
        dockCollectionView.ezl.height(to: collectionView, multiplier: 0.2)

        // Over the arrange cell of the dock, shown on the Shoot page only
        view.addSubview(lastPhotoContainerView)
        lastPhotoContainerView.ezl.top(to: dockCollectionView)
        lastPhotoContainerView.ezl.bottom(to: dockCollectionView)
        lastPhotoContainerView.ezl.leading(to: dockCollectionView)
        lastPhotoContainerView.ezl.width(to: dockCollectionView, multiplier: 1.0 / 3.0)

        lastPhotoContainerView.addSubview(lastPhotoButton)
        lastPhotoButton.ezl.centerInSuperview()
        lastPhotoButton.ezl.heightToSuperview(offset: -LastPhotoConstants.verticalInset)
        lastPhotoButton.ezl.aspectRatio(1.0)

        // Over the dock: it takes the touches of the preset cell
        view.addSubview(presetWheelView)
        presetWheelView.ezl.edges(to: dockCollectionView)
    }

    func setupUI() {
        view.backgroundColor = .black
        cameraContainerContainer.backgroundColor = .clear
        cameraContainerView.backgroundColor = .clear
        cameraContainerView.clipsToBounds = true
        cameraContainerView.layer.cornerRadius = 10.0

        pageControl.numberOfPages = PagerConstants.controlPagesCount + 1

        collectionView.backgroundColor = .clear
        collectionView.isPagingEnabled = true
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.clipsToBounds = false

        collectionView.dataSource = dataSource
        collectionView.delegate = self

        let alignedFlowLayout = collectionView.collectionViewLayout as? AlignedCollectionViewFlowLayout
        alignedFlowLayout?.horizontalAlignment = .justified
        alignedFlowLayout?.scrollDirection = .horizontal
        alignedFlowLayout?.minimumLineSpacing = 0.0
        alignedFlowLayout?.minimumInteritemSpacing = 0.0

        dockCollectionView.backgroundColor = .clear
        dockCollectionView.isScrollEnabled = false
        dockCollectionView.dataSource = dockDataSource
        dockCollectionView.delegate = self

        let dockFlowLayout = dockCollectionView.collectionViewLayout as? AlignedCollectionViewFlowLayout
        dockFlowLayout?.horizontalAlignment = .justified
        dockFlowLayout?.scrollDirection = .horizontal
        dockFlowLayout?.minimumLineSpacing = 0.0
        dockFlowLayout?.minimumInteritemSpacing = 0.0

        presetWheelView.onSelect = { [weak self] index in
            self?.output.didSelectPreset(at: index)
        }
        presetWheelView.onSelectionEnd = { [weak self] in
            self?.output.didEndPresetSelection()
        }
        shootPageView.onSelect = { [weak self] type in
            self?.output.didTapShootSetting(type)
        }
        lastPhotoButton.clipsToBounds = true
        lastPhotoButton.imageView?.contentMode = .scaleAspectFill
        lastPhotoButton.contentHorizontalAlignment = .fill
        lastPhotoButton.contentVerticalAlignment = .fill
        lastPhotoButton.layer.cornerRadius = LastPhotoConstants.cornerRadius
        lastPhotoButton.layer.borderWidth = LastPhotoConstants.borderWidth
        lastPhotoButton.layer.borderColor = UIColor.white.withAlphaComponent(LastPhotoConstants.borderAlpha).cgColor
        lastPhotoButton.accessibilityLabel = "Library"
        lastPhotoButton.addAction(UIAction { [weak self] _ in
            self?.output.didTapLastPhoto()
        }, for: .touchUpInside)

        shootPageView.onFrameTap = { [weak self] point in
            self?.reportFramePoint(point, to: { $0.didTapFrame(at: $1) })
        }
        shootPageView.onFrameHold = { [weak self] point in
            self?.reportFramePoint(point, to: { $0.didHoldFrame(at: $1) })
        }
        presetWheelView.onExpandedChange = { [weak self] isExpanded in
            self?.setDock(hidden: isExpanded)
        }

        arrangeTapRecognizer.isEnabled = false
        collectionView.addGestureRecognizer(arrangeTapRecognizer)

        arrangeDragRecognizer.minimumPressDuration = ArrangeConstants.dragPressDuration
        arrangeDragRecognizer.isEnabled = false
        collectionView.addGestureRecognizer(arrangeDragRecognizer)

        ControlContainerCollectionViewCell.registerFor(collectionView: collectionView)
        ShutterButtonCollectionViewCell.registerFor(collectionView: collectionView)
        ControlContainerCollectionViewCell.registerFor(collectionView: dockCollectionView)
        ShutterButtonCollectionViewCell.registerFor(collectionView: dockCollectionView)
    }
    
}

// MARK: - Pager size
private extension MainCameraViewController {

    /// Folding the device or moving the system bar resizes the pager:
    /// the offset of the current page has to follow the new width
    func updatePagerSizeIfNeeded() {
        guard collectionView.bounds.size != pagerSize else { return }

        let page = pageControl.currentPage
        pagerSize = collectionView.bounds.size

        collectionView.layoutIfNeeded()
        collectionView.contentOffset = CGPoint(x: CGFloat(page) * pagerSize.width, y: 0)

        if focusIndicator != nil {
            cameraContainerContainer.layoutIfNeeded()
            placeFocusIndicator()
        }
    }

    func placeFocusIndicator() {
        guard let focusIndicator = focusIndicator else {
            shootPageView.setFocusIndicator(at: nil, isLocked: false)
            return
        }

        let frameSize = cameraContainerView.bounds.size
        let framePoint = CGPoint(x: focusIndicator.unitPoint.x * frameSize.width,
                                 y: focusIndicator.unitPoint.y * frameSize.height)
        let point = cameraContainerView.convert(framePoint, to: view)

        // The Shoot page fills the pager, but it can be scrolled away at the moment
        shootPageView.setFocusIndicator(at: CGPoint(x: point.x - collectionView.frame.minX,
                                                    y: point.y - collectionView.frame.minY),
                                        isLocked: focusIndicator.isLocked)
    }

}

// MARK: - Shoot page
private extension MainCameraViewController {

    /// On the Shoot page the dock shows the last photo where the arrange
    /// control is. An active arrange mode keeps its control: it is the
    /// only way out of the mode
    func updateShootDock(animated: Bool) {
        let isVisible = pageControl.currentPage == PagerConstants.shootSection && !isArrangeModeActive
        let arrangeCell = dockCollectionView.cellForItem(at: IndexPath(item: 0, section: 0))

        // A reloaded dock comes with a fresh arrange cell, so its state is checked as well
        guard isVisible != isShootDockVisible || arrangeCell?.isHidden != isVisible else { return }

        isShootDockVisible = isVisible
        arrangeCell?.isHidden = isVisible

        UIView.animate(withDuration: animated ? LastPhotoConstants.fadeDuration : 0.0) {
            self.lastPhotoContainerView.alpha = isVisible && !self.presetWheelView.isExpanded ? 1.0 : 0.0
        }
    }

    /// Touches outside the camera frame do not focus anything
    func reportFramePoint(_ point: CGPoint, to report: (MainCameraViewOutputProtocol, CGPoint) -> Void) {
        let framePoint = shootPageView.convert(point, to: cameraContainerView)

        guard cameraContainerView.bounds.contains(framePoint) else { return }

        report(output, framePoint)
    }

    /// Shows where the control of the tapped setting is
    func highlightPendingControl() {
        guard let index = pendingHighlightIndex else { return }

        pendingHighlightIndex = nil

        let indexPath = IndexPath(item: index, section: PagerConstants.controlsSection)

        // The grey frame is a part of the square background image, which is the
        // first image of every control, so the border goes right on it
        guard let embeddedView = collectionView.cellForItem(at: indexPath)?.contentView.subviews.first,
              let controlView = embeddedView.subviews.first,
              let frameView = controlView.subviews.lazy.compactMap({ $0 as? UIImageView }).first,
              let imageWidth = frameView.image?.size.width else {
            return
        }

        embeddedView.layoutIfNeeded()

        let imageScale = frameView.bounds.width / imageWidth
        frameView.layer.cornerRadius = PagerConstants.controlImageCornerRadius * imageScale
        frameView.layer.borderColor = UIColor.Control.yellow.cgColor

        let fade = CABasicAnimation(keyPath: "borderWidth")
        fade.fromValue = PagerConstants.highlightBorderWidth
        fade.toValue = 0.0
        fade.duration = PagerConstants.highlightDuration
        fade.timingFunction = CAMediaTimingFunction(name: .easeIn)

        frameView.layer.add(fade, forKey: "highlight")
    }

}

// MARK: - Preset wheel
private extension MainCameraViewController {

    /// The expanded preset wheel takes the place of the dock controls
    func setDock(hidden: Bool) {
        setNeedsUpdateOfScreenEdgesDeferringSystemGestures()

        UIView.animate(withDuration: 0.25, delay: 0.0, options: [.beginFromCurrentState, .curveEaseOut]) {
            self.dockCollectionView.alpha = hidden ? 0.0 : 1.0
            self.lastPhotoContainerView.alpha = hidden || !self.isShootDockVisible ? 0.0 : 1.0
            self.dockCollectionView.transform = hidden ? CGAffineTransform(scaleX: 0.85, y: 0.85) : .identity
        }
    }

}

// MARK: - Arrange mode gestures
private extension MainCameraViewController {

    /// A disabled control turns the interaction off for its whole view, the
    /// arrange button included, so its taps fall through to the grid.
    /// Enabled controls keep handling the tap with their own button
    @objc func didTapInArrangeMode(_ recognizer: UITapGestureRecognizer) {
        guard let indexPath = collectionView.indexPathForItem(at: recognizer.location(in: collectionView)),
              indexPath.section == PagerConstants.controlsSection else {
            return
        }

        TapticEngineGenerator.generateFeedback(.light)
        output.didTapControl(at: indexPath.item)
    }

    @objc func didDragInArrangeMode(_ recognizer: UILongPressGestureRecognizer) {
        let location = recognizer.location(in: view)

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
        guard let indexPath = collectionView.indexPathForItem(at: view.convert(location, to: collectionView)),
              indexPath.section == PagerConstants.controlsSection,
              let cell = collectionView.cellForItem(at: indexPath),
              let snapshotView = cell.snapshotView(afterScreenUpdates: false) else {
            return
        }

        TapticEngineGenerator.generateFeedback(.medium)

        draggedIndexPath = indexPath
        dragSnapshotView = snapshotView
        // The embedded control view belongs to the view model, so dimming
        // it does not leak into a reused cell after a page flip
        draggedControlView = cell.contentView.subviews.first

        snapshotView.frame = cell.convert(cell.bounds, to: view)
        view.addSubview(snapshotView)

        UIView.animate(withDuration: 0.15) {
            snapshotView.center = location
            snapshotView.transform = CGAffineTransform(scaleX: 1.1, y: 1.1)
            snapshotView.alpha = 0.9
            self.draggedControlView?.alpha = 0.2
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

        UIView.animate(withDuration: 0.15, animations: {
            snapshotView?.alpha = 0.0
        }, completion: { _ in
            snapshotView?.removeFromSuperview()
        })

        guard let location = location else { return }

        if isOverTrash(location) {
            TapticEngineGenerator.generateFeedback(.medium)
            output.didDropControlToTrash(at: sourceIndexPath.item)
        } else if let indexPath = collectionView.indexPathForItem(at: view.convert(location, to: collectionView)),
                  indexPath.section == PagerConstants.controlsSection,
                  indexPath != sourceIndexPath {
            TapticEngineGenerator.generateFeedback(.light)
            output.didMoveControl(from: sourceIndexPath.item, to: indexPath.item)
        }
    }

    func isOverTrash(_ location: CGPoint) -> Bool {
        guard let shutterCell = shutterCell else { return false }

        return shutterCell.convert(shutterCell.bounds, to: view).contains(location)
    }

    /// Holding a dragged control at a side edge turns the pages
    func updatePageFlip(at location: CGPoint?) {
        var direction = 0

        if let location = location {
            if location.x < collectionView.frame.minX + ArrangeConstants.pageFlipEdgeWidth {
                direction = -1
            } else if location.x > collectionView.frame.maxX - ArrangeConstants.pageFlipEdgeWidth {
                direction = 1
            }
        }

        guard direction != pageFlipDirection else { return }

        pageFlipDirection = direction
        pageFlipTimer?.invalidate()
        pageFlipTimer = nil

        guard direction != 0 else { return }

        pageFlipTimer = Timer.scheduledTimer(withTimeInterval: ArrangeConstants.pageFlipInterval,
                                             repeats: true) { [weak self] _ in
            self?.flipPage(by: direction)
        }
    }

    func flipPage(by direction: Int) {
        let page = pageControl.currentPage + direction

        // The Shoot page has no slots to drop a control into
        guard (1..<pageControl.numberOfPages).contains(page) else { return }

        TapticEngineGenerator.generateFeedback(.light)
        collectionView.setContentOffset(CGPoint(x: CGFloat(page) * collectionView.frame.width, y: 0),
                                        animated: true)
    }

}
