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
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        output.onViewDidDisappear()
    }
}

extension MainCameraViewController: UICollectionViewDelegate { 
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView === collectionView else { return }

        let offSet = scrollView.contentOffset.x
        let width = scrollView.frame.width
        let horizontalCenter = width / 2

        pageControl.currentPage = Int(offSet + horizontalCenter) / Int(width)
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

        let sizeByHeight = collectionView.frame.size.height / 5.0

        return .init(width: sizeByWidth, height: sizeByHeight)
    }
    
}

extension MainCameraViewController: MainCameraViewInputProtocol {

    func setup(with sections: [CollectionSectionModel]) {
        dataSource.update(with: sections)

        collectionView.reloadData()
    }

    func setupDock(with sections: [CollectionSectionModel]) {
        dockDataSource.update(with: sections)

        dockCollectionView.reloadData()
    }
    
    func setCaptureAnimation(active: Bool) {
        cameraContainerView.setCaptureAnimation(active: active)
    }

    func setupPresetWheel(with props: PresetWheelViewProps) {
        presetWheelView.setup(with: props)
    }

    func setArrangeMode(active: Bool) {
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
        pageControl.ezl.centerXToSuperview()

        view.addSubview(dockCollectionView)
        dockCollectionView.ezl.topToBottom(of: pageControl, offset: 6)
        dockCollectionView.ezl.leadingToSuperview(usingSafeArea: true)
        dockCollectionView.ezl.trailingToSuperview(usingSafeArea: true)
        dockCollectionView.ezl.bottomToSuperview(usingSafeArea: true)
        // The dock is one row of the same height as the five grid rows
        dockCollectionView.ezl.height(to: collectionView, multiplier: 0.2)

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

        pageControl.numberOfPages = 3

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

// MARK: - Preset wheel
private extension MainCameraViewController {

    /// The expanded preset wheel takes the place of the dock controls
    func setDock(hidden: Bool) {
        setNeedsUpdateOfScreenEdgesDeferringSystemGestures()

        UIView.animate(withDuration: 0.25, delay: 0.0, options: [.beginFromCurrentState, .curveEaseOut]) {
            self.dockCollectionView.alpha = hidden ? 0.0 : 1.0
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
        guard let indexPath = collectionView.indexPathForItem(at: recognizer.location(in: collectionView)) else {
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
            if location.x < ArrangeConstants.pageFlipEdgeWidth {
                direction = -1
            } else if location.x > view.bounds.width - ArrangeConstants.pageFlipEdgeWidth {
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

        guard (0..<pageControl.numberOfPages).contains(page) else { return }

        TapticEngineGenerator.generateFeedback(.light)
        collectionView.setContentOffset(CGPoint(x: CGFloat(page) * collectionView.frame.width, y: 0),
                                        animated: true)
    }

}
