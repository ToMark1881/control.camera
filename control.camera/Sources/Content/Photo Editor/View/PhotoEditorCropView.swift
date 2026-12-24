//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorCropView.swift
//  control.camera
//

import AVFoundation
import EZLayout
import UIKit

/// The frame over the photo that is being cropped. The photo under it is moved by the drags and pinches
final class PhotoEditorCropView: UIView {

    private enum Constants {
        static let borderWidth: CGFloat = 3.0
        static let gridAlpha: CGFloat = 0.5
        static let cellsCount = 3
        static let hintTopOffset: CGFloat = 12.0
        static let hintMinimumInset: CGFloat = 8.0
        /// One step of VoiceOver
        static let accessibleMove: CGFloat = 0.1
        static let accessibleZoom: CGFloat = 1.2
    }

    /// The translation is in the sides of the frame
    var onChange: ((_ translation: CGPoint, _ scale: CGFloat) -> Void)?
    var onChangeEnd: (() -> Void)?

    // MARK: - UI Elements

    private let gridLayer = CAShapeLayer()
    private let borderLayer = CAShapeLayer()
    private let hintView = HintView()

    // MARK: - Private variables

    private lazy var panRecognizer = UIPanGestureRecognizer(target: self, action: #selector(didPan))
    private lazy var pinchRecognizer = UIPinchGestureRecognizer(target: self, action: #selector(didPinch))
    private var aspectRatio: CGFloat = 1.0

    /// Where the photo is drawn
    private var cropFrame: CGRect {
        return AVMakeRect(aspectRatio: CGSize(width: aspectRatio, height: 1.0), insideRect: bounds)
    }

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        updateFrame()
    }

    override func accessibilityIncrement() {
        changeOnce(.zero, scale: Constants.accessibleZoom)
    }

    override func accessibilityDecrement() {
        changeOnce(.zero, scale: 1.0 / Constants.accessibleZoom)
    }

    func setup(aspectRatio: CGFloat) {
        guard aspectRatio != self.aspectRatio else { return }

        self.aspectRatio = aspectRatio
        updateFrame()
    }

}

// MARK: - UIGestureRecognizerDelegate
extension PhotoEditorCropView: UIGestureRecognizerDelegate {

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        return [panRecognizer, pinchRecognizer].contains(otherGestureRecognizer)
    }

}

private extension PhotoEditorCropView {

    func changeOnce(_ translation: CGPoint, scale: CGFloat) {
        onChange?(translation, scale)
        onChangeEnd?()
    }

    /// - Parameter translation: where the photo goes under the frame
    func makeMoveAction(_ name: String, _ translation: CGPoint) -> UIAccessibilityCustomAction {
        return UIAccessibilityCustomAction(name: name) { [weak self] _ in
            self?.changeOnce(translation, scale: 1.0)
            return true
        }
    }

    @objc func didPan(_ recognizer: UIPanGestureRecognizer) {
        let translation = recognizer.translation(in: self)
        let size = cropFrame.size
        recognizer.setTranslation(.zero, in: self)

        if size.width > 0.0, size.height > 0.0 {
            onChange?(CGPoint(x: translation.x / size.width, y: translation.y / size.height), 1.0)
        }

        finishIfNeeded(after: recognizer, other: pinchRecognizer)
    }

    @objc func didPinch(_ recognizer: UIPinchGestureRecognizer) {
        if recognizer.scale > 0.0 {
            onChange?(.zero, recognizer.scale)
        }

        recognizer.scale = 1.0
        finishIfNeeded(after: recognizer, other: panRecognizer)
    }

    /// A drag and a pinch at the same time are one change
    func finishIfNeeded(after recognizer: UIGestureRecognizer, other: UIGestureRecognizer) {
        let activeStates: [UIGestureRecognizer.State] = [.began, .changed]

        guard !activeStates.contains(recognizer.state), !activeStates.contains(other.state) else { return }

        onChangeEnd?()
    }

    func updateFrame() {
        let frame = cropFrame
        let grid = UIBezierPath()

        for index in 1..<Constants.cellsCount {
            let part = CGFloat(index) / CGFloat(Constants.cellsCount)
            grid.move(to: CGPoint(x: frame.minX + frame.width * part, y: frame.minY))
            grid.addLine(to: CGPoint(x: frame.minX + frame.width * part, y: frame.maxY))
            grid.move(to: CGPoint(x: frame.minX, y: frame.minY + frame.height * part))
            grid.addLine(to: CGPoint(x: frame.maxX, y: frame.minY + frame.height * part))
        }

        let inset = Constants.borderWidth / 2.0

        // The photo under the frame changes at once
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gridLayer.path = grid.cgPath
        borderLayer.path = UIBezierPath(rect: frame.insetBy(dx: inset, dy: inset)).cgPath
        CATransaction.commit()
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        gridLayer.strokeColor = UIColor.white.withAlphaComponent(Constants.gridAlpha).cgColor
        gridLayer.lineWidth = 1.0
        borderLayer.strokeColor = UIColor.white.cgColor
        borderLayer.lineWidth = Constants.borderWidth
        [gridLayer, borderLayer].forEach({ $0.fillColor = nil })

        hintView.setup(text: LS.Editor.cropHint, isHighlighted: false)

        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        accessibilityLabel = LS.Editor.crop
        accessibilityHint = LS.Editor.cropAccessibilityHint
        accessibilityCustomActions = [
            makeMoveAction(LS.Editor.moveLeft, CGPoint(x: -Constants.accessibleMove, y: 0.0)),
            makeMoveAction(LS.Editor.moveRight, CGPoint(x: Constants.accessibleMove, y: 0.0)),
            makeMoveAction(LS.Editor.moveUp, CGPoint(x: 0.0, y: -Constants.accessibleMove)),
            makeMoveAction(LS.Editor.moveDown, CGPoint(x: 0.0, y: Constants.accessibleMove))
        ]

        [panRecognizer, pinchRecognizer].forEach({
            $0.delegate = self
            addGestureRecognizer($0)
        })
    }

    func setupSubviews() {
        layer.addSublayer(gridLayer)
        layer.addSublayer(borderLayer)
        addSubview(hintView)
    }

    func setupLayout() {
        hintView.ezl.centerXToSuperview()
        hintView.ezl.leadingToSuperview(offset: Constants.hintMinimumInset, relation: .greaterThanOrEqual)
        hintView.ezl.topToSuperview(offset: Constants.hintTopOffset)
    }

}
