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

    let cameraContainerContainer = UIView()
    var cameraContainerView = CameraContainerView()

    private let presetWheelView = PresetWheelView()
    private let shootPageView = ShootPageView()
    /// The Shoot page is the first page of the board
    private lazy var boardView = ControlBoardView(firstPageView: shootPageView)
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
    }

    /// The focus indicator in fractions of the camera frame: the frame resizes with the screen
    private var focusIndicator: (unitPoint: CGPoint, isLocked: Bool)?

    var cameraContainerAspectRatioConstraint: NSLayoutConstraint!

    /// A wheel drag at the bottom edge must not start a system gesture
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        return presetWheelView.isExpanded ? .bottom : []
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
    
    override func applicationDidEnterBackground() {
        super.applicationDidEnterBackground()
        output.onApplicationDidEnterBackground()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        output.onViewDidDisappear()
    }
}

extension MainCameraViewController: MainCameraViewInputProtocol {

    var libraryOrigin: LibraryOrigin? {
        guard boardView.isFirstPageDockVisible, let image = lastPhotoButton.image(for: .normal) else { return nil }

        return LibraryOrigin(frame: lastPhotoButton.convert(lastPhotoButton.bounds, to: nil), image: image)
    }

    func setup(with sections: [CollectionSectionModel]) {
        boardView.setup(with: sections)
    }

    func setupDock(with sections: [CollectionSectionModel]) {
        boardView.setupDock(with: sections)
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
        boardView.showControl(at: index)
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
        boardView.setArrangeMode(active: active)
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
            self.boardView.pagerView.alpha = isActive ? 1.0 : 0.1
        }
    }
    
    func updateControlsBacking(with lumaMap: PreviewLumaMap) {
        let cameraSize = cameraContainerView.bounds.size

        guard cameraSize.width > 0.0, cameraSize.height > 0.0 else { return }

        children
            .compactMap({ $0 as? BaseSwitchControlViewController })
            .filter({ $0.view.window != nil })
            .forEach { control in
                let frame = boardView.restingFrame(of: control.view, in: cameraContainerView)
                let unitRect = CGRect(x: frame.minX / cameraSize.width,
                                      y: frame.minY / cameraSize.height,
                                      width: frame.width / cameraSize.width,
                                      height: frame.height / cameraSize.height)

                control.setBacking(alpha: lumaMap.backingAlpha(in: unitRect))
            }
    }
    
}

// MARK: - Control adjusting
extension MainCameraViewController: SwitchControlContainer {

    func setAdjusting(_ isAdjusting: Bool, controlView: UIView) {
        boardView.setAdjusting(isAdjusting, controlView: controlView)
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

        view.addSubview(boardView)
        boardView.ezl.edgesToSuperview(usingSafeArea: true)

        // In the place of the arrange control, shown on the Shoot page only
        boardView.firstPageDockView.addSubview(lastPhotoButton)
        lastPhotoButton.ezl.centerInSuperview()
        lastPhotoButton.ezl.heightToSuperview(offset: -LastPhotoConstants.verticalInset)
        lastPhotoButton.ezl.aspectRatio(1.0)

        // Over the dock: it takes the touches of the preset cell
        view.addSubview(presetWheelView)
        presetWheelView.ezl.edges(to: boardView.dockView)
    }

    func setupUI() {
        view.backgroundColor = .black
        cameraContainerContainer.backgroundColor = .clear
        cameraContainerView.backgroundColor = .clear
        cameraContainerView.clipsToBounds = true
        cameraContainerView.layer.cornerRadius = 10.0

        boardView.onControlTap = { [weak self] index in
            self?.output.didTapControl(at: index)
        }
        boardView.onControlMove = { [weak self] sourceIndex, destinationIndex in
            self?.output.didMoveControl(from: sourceIndex, to: destinationIndex)
        }
        boardView.onControlTrash = { [weak self] index in
            self?.output.didDropControlToTrash(at: index)
        }
        boardView.onResize = { [weak self] in
            guard let self = self, self.focusIndicator != nil else { return }

            self.cameraContainerContainer.layoutIfNeeded()
            self.placeFocusIndicator()
        }

        presetWheelView.onSelect = { [weak self] index in
            self?.output.didSelectPreset(at: index)
        }
        presetWheelView.onSelectionEnd = { [weak self] in
            self?.output.didEndPresetSelection()
        }
        shootPageView.onSelect = { [weak self] type in
            self?.output.didTapShootSetting(type)
        }
        shootPageView.onTrialTap = { [weak self] in
            self?.output.didTapTrial()
        }
        lastPhotoButton.clipsToBounds = true
        lastPhotoButton.imageView?.contentMode = .scaleAspectFill
        lastPhotoButton.contentHorizontalAlignment = .fill
        lastPhotoButton.contentVerticalAlignment = .fill
        lastPhotoButton.layer.cornerRadius = LastPhotoConstants.cornerRadius
        lastPhotoButton.layer.borderWidth = LastPhotoConstants.borderWidth
        lastPhotoButton.layer.borderColor = UIColor.white.withAlphaComponent(LastPhotoConstants.borderAlpha).cgColor
        lastPhotoButton.accessibilityLabel = LS.Library.title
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
            self?.setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
            self?.boardView.setDock(hidden: isExpanded)
        }
    }
    
}

// MARK: - Shoot page
private extension MainCameraViewController {

    func placeFocusIndicator() {
        guard let focusIndicator = focusIndicator else {
            shootPageView.setFocusIndicator(at: nil, isLocked: false)
            return
        }

        let frameSize = cameraContainerView.bounds.size
        let framePoint = CGPoint(x: focusIndicator.unitPoint.x * frameSize.width,
                                 y: focusIndicator.unitPoint.y * frameSize.height)
        let point = cameraContainerView.convert(framePoint, to: boardView)

        // The Shoot page fills the pager, but it can be scrolled away at the moment
        shootPageView.setFocusIndicator(at: CGPoint(x: point.x - boardView.pagerView.frame.minX,
                                                    y: point.y - boardView.pagerView.frame.minY),
                                        isLocked: focusIndicator.isLocked)
    }

    /// Touches outside the camera frame do not focus anything
    func reportFramePoint(_ point: CGPoint, to report: (MainCameraViewOutputProtocol, CGPoint) -> Void) {
        let framePoint = shootPageView.convert(point, to: cameraContainerView)

        guard cameraContainerView.bounds.contains(framePoint) else { return }

        report(output, framePoint)
    }

}
