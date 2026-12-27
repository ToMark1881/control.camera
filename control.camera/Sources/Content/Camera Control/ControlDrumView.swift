//
//  ControlDrumView.swift
//  control.camera
//

import EZLayout
import UIKit

/// The lines of a control. At rest it draws nothing: the static lines image is
/// on the screen instead. A touch turns the lines into a drum that rolls under
/// the finger, one line for one value, and the callout next to the control
/// shows the value that the finger covers.
///
/// All the movement comes from one display link, which only runs while
/// something moves
final class ControlDrumView: UIView {

    private enum Constants {
        /// The space the control images are drawn in. The view scales it to its size
        static let side: CGFloat = 114.0
        static let center: CGFloat = 57.0
        static let cornerRadius: CGFloat = 10.0

        // The lines at rest repeat the "Control Interactive Lines" image,
        // so the switch between them can't be seen
        static let restLineSize = CGSize(width: 16.45, height: 2.48)
        static let restLineCenter = CGPoint(x: 57.64, y: 56.37)
        static let restLineSpacing: CGFloat = 7.35
        static let restLineOpacity: CGFloat = 0.13
        static let restVisibleOffset: CGFloat = 7.5

        // The lines on the drum
        static let drumRadius: CGFloat = 54.0
        static let lineWidth: CGFloat = 62.0
        static let lineOpacity: CGFloat = 0.55
        static let lineMinimumHeight: CGFloat = 0.6
        static let lineMaximumHeight: CGFloat = 1.5
        static let markedLineExtraWidth: CGFloat = 14.0
        static let selectedLineExtraWidth: CGFloat = 24.0
        static let selectedLineExtraHeight: CGFloat = 2.7
        static let pulseExtraWidth: CGFloat = 8.0
        /// Lines on each side of the selected one
        static let sideLinesCount = 10

        static let backdropAlpha: CGFloat = 0.35
        static let borderAlpha: CGFloat = 0.55

        // Movement. Time constants are in seconds
        static let appearTime: CGFloat = 0.05
        static let disappearTime: CGFloat = 0.11
        static let pulseTime: CGFloat = 0.08
        static let selectionTime: CGFloat = 0.03
        static let catchUpTime: CGFloat = 0.04
        static let snapTime: CGFloat = 0.05
        static let throwTime: CGFloat = 0.14
        static let returnTime: CGFloat = 0.09
        static let settleThreshold: CGFloat = 0.002
        static let maximumFrameTime: CFTimeInterval = 1.0 / 30.0
        static let frameRateRange = CAFrameRateRange(minimum: 60.0, maximum: 120.0, preferred: 120.0)

        /// How far a flick carries the drum: seconds of the release velocity
        static let throwDistanceTime: CGFloat = 0.17
        static let minimumThrow: CGFloat = 0.6
        static let maximumThrow: CGFloat = 14.0
        /// The lines are pulled to the center a little, like a click wheel
        static let detentPower: CGFloat = 1.5
        /// Keeps a finger that rests between two lines from flickering the value
        static let rowHysteresis: CGFloat = 0.05
        static let rubberBandLength: CGFloat = 0.45
        static let rubberBandSoftness: CGFloat = 1.5

        // How long the drum stays after the finger is gone
        static let tapHoldTime: CFTimeInterval = 0.25
        static let dragHoldTime: CFTimeInterval = 0.25
        static let returnHoldTime: CFTimeInterval = 0.6
    }

    // MARK: - Configuration

    /// The static lines, shown at rest
    weak var restView: UIView?
    /// They give their place to the drum while it is active
    var fadingViews = [UIView]()
    /// Holds the callout: it has to be above the neighbour controls
    weak var calloutHostView: UIView?

    /// nil when the drum has no ends: a control that only rolls on a tap
    var rowsCount: Int?
    /// The row with a longer line: the default value
    var markedRow: Int?
    /// The distance between the lines, in the space of the control image
    var lineSpacing: CGFloat = 13.0
    var isDirectionInverted = false

    /// The drum has come to another row under the finger or after a flick.
    /// Called not more than once per frame
    var onRowChange: ((Int) -> Void)?
    /// The row is final: the finger is gone and the drum won't pass other rows
    var onSelectionEnd: (() -> Void)?
    /// The user drags the drum, false when it has come back to rest
    var onAdjustingChange: ((Bool) -> Void)?

    private(set) var row = 0
    private(set) var isDragging = false

    var isActive: Bool {
        return displayLink != nil || activity > 0.0
    }

    // MARK: - UI Elements

    private let calloutView = ControlDrumCalloutView()
    private let contentLayer = CALayer()
    private let backdropLayer = CALayer()
    private let lineLayers = (0...Constants.sideLinesCount * 2).map({ _ in CALayer() })
    private let selectedLineLayer = CALayer()

    // MARK: - Private variables

    /// The fractional row in the center of the drum
    private var position: CGFloat = 0.0
    private var targetPosition: CGFloat = 0.0
    private var settleTime = Constants.snapTime

    private var dragStartPosition: CGFloat = 0.0
    private var dragPosition: CGFloat = 0.0
    /// The way the finger has made before the drag was recognized: the drum
    /// catches up with it instead of a jump
    private var dragLag: CGFloat = 0.0

    /// 0 at rest, 1 when the lines are on the drum
    private var activity: CGFloat = 0.0
    /// Goes from 1 to 0 after every click
    private var pulse: CGFloat = 0.0
    /// The selected line takes its look over from the previous one: 0 to 1.
    /// It belongs to the row and not to the center of the drum, so the
    /// selected line stands out even if the finger rests between two lines
    private var selection: CGFloat = 1.0
    private var previousRow: Int?
    private var isTouched = false
    private var holdEndTime: CFTimeInterval = 0.0

    /// The movement was not made by the user: rows are not reported
    private var isSilent = false
    private var hasUnfinishedSelection = false
    private var isAdjusting = false {
        didSet {
            if oldValue != isAdjusting {
                onAdjustingChange?(isAdjusting)
            }
        }
    }

    private var displayLink: CADisplayLink?
    private var lastFrameTime: CFTimeInterval = 0.0

    private var scale: CGFloat {
        return bounds.width / Constants.side
    }

    private var lastRow: Int? {
        return rowsCount.map({ max($0 - 1, 0) })
    }

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        performWithoutActions {
            contentLayer.position = CGPoint(x: bounds.midX, y: bounds.midY)
            contentLayer.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
        }
    }

    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)

        // The display link retains the view
        if newWindow == nil {
            reset()
        }
    }

    func setTitle(_ title: String?) {
        calloutView.titleLabel.text = title
    }

    /// Without a value there is no callout
    func setCallout(value: String?) {
        calloutView.valueLabel.text = value
    }

    // MARK: - Rows

    /// Shows the row that was set outside of the drum
    func select(row: Int) {
        guard row != self.row || !isActive else { return }

        // The value was taken back in the middle of the drag
        reset()
        self.row = row
        position = CGFloat(row)
        targetPosition = position
    }

    /// Rolls back to the row without reporting the rows on the way
    func rollBack(to row: Int) {
        guard isActive else {
            select(row: row)
            return
        }

        isTouched = false
        isDragging = false
        isSilent = true
        hasUnfinishedSelection = false
        roll(to: CGFloat(row), time: Constants.returnTime, holdTime: Constants.returnHoldTime)
    }

    /// One click for a control without a scale
    func click() {
        isSilent = true
        pulse = 1.0
        roll(to: targetPosition.rounded() + 1.0, time: Constants.snapTime, holdTime: Constants.tapHoldTime)
    }

    // MARK: - Touches

    func touchDown() {
        guard !isTouched else { return }

        isTouched = true
        isSilent = false
        // A touch stops the rolling drum
        targetPosition = CGFloat(row)
        settleTime = Constants.snapTime
        startDisplayLink()
    }

    func touchUp() {
        guard isTouched, !isDragging else { return }

        isTouched = false
        hold(for: Constants.tapHoldTime)
        endSelectionIfNeeded()
        startDisplayLink()
    }

    /// - Parameter translation: the distance the finger has already made
    func beginDrag(with translation: CGFloat) {
        touchDown()

        isDragging = true
        isAdjusting = true
        dragStartPosition = position
        dragLag = rows(for: translation)
        drag(to: translation)
    }

    func drag(to translation: CGFloat) {
        guard isDragging else { return }

        dragPosition = dragStartPosition + rows(for: translation)
        followFinger()
        render()
        startDisplayLink()
    }

    /// - Parameter velocity: points per second
    func endDrag(with velocity: CGFloat) {
        guard isDragging else { return }

        isDragging = false
        isTouched = false

        let limit = Constants.maximumThrow
        let throwDistance = min(max(rows(for: velocity) * Constants.throwDistanceTime, -limit), limit)
        let isThrown = abs(throwDistance) > Constants.minimumThrow && !UIAccessibility.isReduceMotionEnabled

        roll(to: isThrown ? clamped((position + throwDistance).rounded()) : CGFloat(row),
             time: isThrown ? Constants.throwTime : Constants.snapTime,
             holdTime: Constants.dragHoldTime)
        endSelectionIfNeeded()
    }

}

// MARK: - Movement
private extension ControlDrumView {

    func rows(for distance: CGFloat) -> CGFloat {
        guard scale > 0.0 else { return 0.0 }

        return (isDirectionInverted ? -distance : distance) / (lineSpacing * scale)
    }

    func clamped(_ position: CGFloat) -> CGFloat {
        guard let lastRow = lastRow else { return position }

        return min(max(position, 0.0), CGFloat(lastRow))
    }

    func rubberBanded(_ position: CGFloat) -> CGFloat {
        let edge = clamped(position)
        let excess = position - edge

        guard excess != 0.0 else { return position }

        let stretch = Constants.rubberBandLength * (1.0 - exp(-abs(excess) / Constants.rubberBandSoftness))

        return edge + (excess > 0.0 ? stretch : -stretch)
    }

    func hold(for time: CFTimeInterval) {
        holdEndTime = max(holdEndTime, CACurrentMediaTime() + time)
    }

    func roll(to position: CGFloat, time: CGFloat, holdTime: CFTimeInterval) {
        targetPosition = position
        settleTime = time
        hold(for: holdTime)
        startDisplayLink()
    }

    func followFinger() {
        position = rubberBanded(dragPosition - dragLag)
        updateRow()
    }

    func updateRow() {
        guard abs(position - CGFloat(row)) > 0.5 + Constants.rowHysteresis else { return }

        let newRow = Int(clamped(position.rounded()))

        guard newRow != row else { return }

        previousRow = row
        row = newRow
        selection = 0.0

        guard !isSilent else { return }

        pulse = 1.0
        hasUnfinishedSelection = true
        onRowChange?(newRow)
    }

    func endSelectionIfNeeded() {
        guard hasUnfinishedSelection, !isTouched, CGFloat(row) == targetPosition else { return }

        hasUnfinishedSelection = false
        onSelectionEnd?()
    }

    func reset() {
        stopDisplayLink()

        isTouched = false
        isDragging = false
        isSilent = false
        hasUnfinishedSelection = false
        holdEndTime = 0.0
        position = CGFloat(row)
        targetPosition = position
        dragLag = 0.0
        pulse = 0.0
        selection = 1.0
        activity = 0.0
        isAdjusting = false
        render()
    }

}

// MARK: - Display link
private extension ControlDrumView {

    func startDisplayLink() {
        guard displayLink == nil, window != nil else { return }

        let displayLink = CADisplayLink(target: self, selector: #selector(didStep))
        displayLink.preferredFrameRateRange = Constants.frameRateRange
        displayLink.add(to: .main, forMode: .common)
        self.displayLink = displayLink
        lastFrameTime = 0.0
    }

    func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc func didStep(_ displayLink: CADisplayLink) {
        let time = displayLink.timestamp
        let elapsedTime = lastFrameTime > 0.0 ? time - lastFrameTime : displayLink.duration
        let frameTime = CGFloat(min(elapsedTime, Constants.maximumFrameTime))
        let isHeld = isTouched || CACurrentMediaTime() < holdEndTime
        lastFrameTime = time

        activity = approach(isHeld ? 1.0 : 0.0,
                            from: activity,
                            time: isHeld ? Constants.appearTime : Constants.disappearTime,
                            frameTime: frameTime)
        pulse = approach(0.0, from: pulse, time: Constants.pulseTime, frameTime: frameTime)
        selection = approach(1.0, from: selection, time: Constants.selectionTime, frameTime: frameTime)

        if isDragging {
            dragLag = approach(0.0, from: dragLag, time: Constants.catchUpTime, frameTime: frameTime)
            followFinger()
        } else {
            position = approach(targetPosition, from: position, time: settleTime, frameTime: frameTime)
            updateRow()
            endSelectionIfNeeded()
        }

        // The value could be taken back by the callbacks above
        guard self.displayLink != nil else { return }

        if !isHeld {
            isAdjusting = false
        }

        render()

        let isSettled = isDragging ? dragLag == 0.0 : position == targetPosition

        if isSettled, pulse == 0.0, selection == 1.0, isTouched ? activity == 1.0 : (!isHeld && activity == 0.0) {
            stopDisplayLink()
        }
    }

    func approach(_ target: CGFloat, from value: CGFloat, time: CGFloat, frameTime: CGFloat) -> CGFloat {
        let newValue = target + (value - target) * exp(-frameTime / time)

        return abs(newValue - target) < Constants.settleThreshold ? target : newValue
    }

}

// MARK: - Drawing
private extension ControlDrumView {

    func render() {
        restView?.isHidden = activity > 0.0
        contentLayer.isHidden = activity == 0.0
        fadingViews.forEach({ $0.alpha = 1.0 - activity })
        renderCallout()

        guard activity > 0.0 else { return }

        performWithoutActions {
            backdropLayer.opacity = Float(activity)
            renderLines()
        }
    }

    func renderLines() {
        let offset = position - CGFloat(row)
        let detentOffset = 0.5 * pow(abs(2.0 * offset), Constants.detentPower) * (offset < 0.0 ? -1.0 : 1.0)
        let lineAngle = lineSpacing / Constants.drumRadius
        let direction: CGFloat = isDirectionInverted ? -1.0 : 1.0

        for (index, layer) in lineLayers.enumerated() {
            let lineRow = row + index - Constants.sideLinesCount
            let distance = CGFloat(lineRow - row) - detentOffset
            let isOnScale = rowsCount.map({ (0..<$0).contains(lineRow) }) ?? true

            let angle = min(max(distance * lineAngle, -.pi / 2.0), .pi / 2.0)
            let facing = cos(angle)
            let lineSelection = lineRow == row ? selection : (lineRow == previousRow ? 1.0 - selection : 0.0)

            let drumWidth = Constants.lineWidth
                + (lineRow == markedRow ? Constants.markedLineExtraWidth : 0.0)
                + lineSelection * (Constants.selectedLineExtraWidth + pulse * Constants.pulseExtraWidth)
            let drumHeight = interpolate(Constants.lineMinimumHeight, Constants.lineMaximumHeight, facing)
                + lineSelection * Constants.selectedLineExtraHeight
            let drumOpacity = isOnScale
                ? facing * facing * Constants.lineOpacity + lineSelection * (1.0 - Constants.lineOpacity)
                : 0.0
            let restOpacity = abs(distance) <= Constants.restVisibleOffset ? Constants.restLineOpacity : 0.0

            layer.bounds.size = CGSize(width: interpolate(Constants.restLineSize.width, drumWidth, activity),
                                       height: interpolate(Constants.restLineSize.height, drumHeight, activity))
            layer.position = CGPoint(
                x: interpolate(Constants.restLineCenter.x, Constants.center, activity),
                y: interpolate(Constants.restLineCenter.y - direction * distance * Constants.restLineSpacing,
                               Constants.center - direction * Constants.drumRadius * sin(angle),
                               activity)
            )
            layer.opacity = Float(interpolate(restOpacity, drumOpacity, activity))
        }

        // The yellow line lies over the white one: no color has to be mixed
        let lineLayer = lineLayers[Constants.sideLinesCount]
        selectedLineLayer.bounds.size = lineLayer.bounds.size
        selectedLineLayer.position = lineLayer.position
        selectedLineLayer.opacity = Float(activity)
    }

    func interpolate(_ start: CGFloat, _ end: CGFloat, _ progress: CGFloat) -> CGFloat {
        return start + (end - start) * progress
    }

    func renderCallout() {
        guard activity > 0.0, calloutView.hasValue, let hostView = calloutHostView else {
            calloutView.removeFromSuperview()
            return
        }

        if calloutView.superview !== hostView {
            hostView.addSubview(calloutView)
        }

        calloutView.place(nextTo: convert(bounds, to: hostView), in: hostView)
        calloutView.alpha = activity
    }

    func performWithoutActions(_ changes: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        changes()
        CATransaction.commit()
    }

}

// MARK: - Setup
private extension ControlDrumView {

    func setupAppearance() {
        isUserInteractionEnabled = false

        contentLayer.bounds = CGRect(x: 0.0, y: 0.0, width: Constants.side, height: Constants.side)
        contentLayer.isHidden = true
        layer.addSublayer(contentLayer)

        backdropLayer.frame = contentLayer.bounds
        backdropLayer.cornerRadius = Constants.cornerRadius
        backdropLayer.backgroundColor = UIColor.black.withAlphaComponent(Constants.backdropAlpha).cgColor
        backdropLayer.borderColor = UIColor.white.withAlphaComponent(Constants.borderAlpha).cgColor
        backdropLayer.borderWidth = 1.0
        contentLayer.addSublayer(backdropLayer)

        lineLayers.forEach { layer in
            layer.backgroundColor = UIColor.white.cgColor
            contentLayer.addSublayer(layer)
        }

        selectedLineLayer.backgroundColor = UIColor.Control.yellow.cgColor
        contentLayer.addSublayer(selectedLineLayer)
    }

}

/// The title and the value of the control while the finger is over it
private final class ControlDrumCalloutView: UIView {

    private enum Constants {
        static let height: CGFloat = 54.0
        static let spacing: CGFloat = 6.0
        static let cornerRadius: CGFloat = 10.0
        static let backgroundAlpha: CGFloat = 0.85
        static let titleAlpha: CGFloat = 0.7
        static let titleFontSize: CGFloat = 11.0
        static let valueFontSize: CGFloat = 24.0
        static let minimumScaleFactor: CGFloat = 0.5
        static let horizontalInset: CGFloat = 6.0
        static let titleTopOffset: CGFloat = 8.0
        static let valueBottomOffset: CGFloat = 5.0
    }

    var hasValue: Bool {
        return valueLabel.text != nil
    }

    // MARK: - UI Elements

    let titleLabel = UILabel()
    let valueLabel = UILabel()

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Above the control. The top row has no room there, so its callout goes
    /// to the side that the hand does not cover. It is as wide as the control,
    /// a long title or value makes it wider
    func place(nextTo controlFrame: CGRect, in hostView: UIView) {
        let textWidth = max(titleLabel.intrinsicContentSize.width,
                            valueLabel.intrinsicContentSize.width * Constants.minimumScaleFactor)
        let width = max(controlFrame.width, (textWidth + 2.0 * Constants.horizontalInset).rounded(.up))
        let offset = Constants.spacing + Constants.height
        var center = CGPoint(x: controlFrame.midX, y: controlFrame.minY - offset + Constants.height / 2.0)

        if controlFrame.minY - offset < hostView.safeAreaInsets.top {
            let isOnTheLeft = controlFrame.midX < hostView.bounds.width / 3.0
            let sideOffset = (controlFrame.width + width) / 2.0 + Constants.spacing

            center.x += isOnTheLeft ? sideOffset : -sideOffset
            center.y = controlFrame.midY
        }

        center.x = min(max(center.x, width / 2.0), hostView.bounds.width - width / 2.0)
        bounds.size = CGSize(width: width, height: Constants.height)
        self.center = center
    }

}

private extension ControlDrumCalloutView {

    func setupAppearance() {
        isUserInteractionEnabled = false
        // The labels of the control itself stay accessible
        accessibilityElementsHidden = true
        backgroundColor = UIColor.black.withAlphaComponent(Constants.backgroundAlpha)
        layer.cornerRadius = Constants.cornerRadius

        titleLabel.font = .touchSans(weight: .regular, size: Constants.titleFontSize)
        titleLabel.textColor = UIColor.white.withAlphaComponent(Constants.titleAlpha)
        valueLabel.font = .touchSans(weight: .regular, size: Constants.valueFontSize)
        valueLabel.textColor = .white

        [titleLabel, valueLabel].forEach { label in
            label.textAlignment = .center
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = Constants.minimumScaleFactor
        }
    }

    func setupSubviews() {
        addSubview(titleLabel)
        addSubview(valueLabel)
    }

    func setupLayout() {
        titleLabel.ezl.topToSuperview(offset: Constants.titleTopOffset)
        titleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))

        valueLabel.ezl.bottomToSuperview(offset: -Constants.valueBottomOffset)
        valueLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))
    }

}
