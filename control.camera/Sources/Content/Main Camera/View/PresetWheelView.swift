//
//  PresetWheelView.swift
//  control.camera
//

import EZLayout
import UIKit

struct PresetWheelViewProps: Equatable {
    let title: String
    let names: [String]
    let selectedIndex: Int
    /// The rows with the PRO mark
    var lockedIndexes = Set<Int>()
}

/// The preset picker of the dock. Collapsed, it is an invisible touch area
/// over the preset cell. A touch expands it into a wheel across the whole
/// dock, the same touch scrolls it, and it collapses after the selection
final class PresetWheelView: UIView {

    private enum Constants {
        static let rowHeight: CGFloat = 26.0
        static let listWidth: CGFloat = 170.0
        static let markerSize = CGSize(width: 16.0, height: 3.0)
        static let markerOffset: CGFloat = 10.0
        static let listOffset: CGFloat = 14.0
        static let fontSize: CGFloat = 13.0
        static let badgeText = "PRO"
        static let badgeFontSize: CGFloat = 8.0
        static let badgeOffset: CGFloat = 8.0

        /// The part of the dock that opens the wheel: the preset cell
        static let touchAreaWidthRatio: CGFloat = 1.0 / 3.0
        static let tapSlop: CGFloat = 5.0
        static let expandOffset: CGFloat = 64.0

        static let rubberBandFactor: CGFloat = 0.3
        /// How far a flick carries the wheel: seconds of the release velocity
        static let throwTime: CGFloat = 0.17
        static let velocityMaxAge: TimeInterval = 0.08
        static let velocitySamples = 6
        static let settleTimeConstant: CFTimeInterval = 0.085
        static let settleThreshold: CGFloat = 0.004

        /// A row has to stay under the marker this long to be selected, so
        /// a flick does not apply every preset it passes
        static let selectionDelay: TimeInterval = 0.06
        static let collapseDelay: TimeInterval = 0.5
        /// A tap without a drag keeps the wheel open long enough to use it
        static let tapCollapseDelay: TimeInterval = 1.4
    }

    /// Fires while the wheel still moves, for every row it stays on
    var onSelect: ((Int) -> Void)?
    /// The wheel has stopped after at least one `onSelect`
    var onSelectionEnd: (() -> Void)?
    var onExpandedChange: ((Bool) -> Void)?

    private(set) var isExpanded = false

    // MARK: - UI Elements

    private let contentView = UIView()
    private let titleLabel = UILabel()
    private let markerView = UIView()
    private let listView = UIView()
    private let listMaskLayer = CAGradientLayer()
    private var rowLabels = [UILabel]()

    // MARK: - Private variables

    private var props: PresetWheelViewProps?
    /// The fractional row under the marker
    private var position: CGFloat = 0.0
    /// The row under the marker: it ticks while the wheel moves
    private var highlightedIndex = 0
    /// The row that was reported with `onSelect`
    private var selectedIndex = 0
    /// `onSelect` was called, and the wheel has not stopped since
    private var isSelecting = false

    private var dragStartY: CGFloat = 0.0
    private var dragStartPosition: CGFloat = 0.0
    private var didDrag = false
    private var wasExpandedOnTouch = false
    private var samples = [(time: TimeInterval, y: CGFloat)]()

    private var targetIndex: Int?
    private var collapseDelay = Constants.collapseDelay
    private var displayLink: CADisplayLink?
    private var collapseWorkItem: DispatchWorkItem?
    private var selectionWorkItem: DispatchWorkItem?

    private var lastRow: Int {
        return max(rowLabels.count - 1, 0)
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

        // The list is a grandchild: its frame is not resolved yet
        contentView.layoutIfNeeded()
        listMaskLayer.frame = listView.bounds
        layoutRows()
    }

    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)

        // The display link retains the view
        if newWindow == nil {
            stopSettling()
        }
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard bounds.contains(point) else { return false }

        return isExpanded || point.x >= bounds.width * (1.0 - Constants.touchAreaWidthRatio)
    }

    /// The same as a tap on the preset cell
    func expand() {
        guard !isExpanded else { return }

        collapseWorkItem?.cancel()
        setExpanded(true)
        settle(to: nearestRow, collapseAfter: Constants.tapCollapseDelay)
    }

    func setup(with props: PresetWheelViewProps) {
        guard props != self.props else { return }

        let didChangeRows = props.names != self.props?.names || props.lockedIndexes != self.props?.lockedIndexes
        self.props = props

        titleLabel.text = props.title.uppercased(with: .current)
        selectionWorkItem?.cancel()
        selectedIndex = props.selectedIndex

        if didChangeRows {
            rebuildRows(with: props)
        }

        if isExpanded {
            position = min(position, CGFloat(lastRow))
        } else {
            position = CGFloat(selectedIndex)
        }

        highlightedIndex = nearestRow
        layoutRows()
    }

}

// MARK: - Touch handling
private extension PresetWheelView {

    @objc func didPress(_ recognizer: UILongPressGestureRecognizer) {
        let location = recognizer.location(in: self)

        switch recognizer.state {
        case .began:
            beginDrag(at: location)
        case .changed:
            if abs(location.y - dragStartY) > Constants.tapSlop {
                didDrag = true
            }

            position = rubberBanded(dragStartPosition - (location.y - dragStartY) / Constants.rowHeight)
            samples.append((CACurrentMediaTime(), location.y))
            samples = Array(samples.suffix(Constants.velocitySamples))
            updateRows()
        case .ended:
            endDrag(at: location)
        default:
            settle(to: nearestRow, collapseAfter: Constants.collapseDelay)
        }
    }

    func beginDrag(at location: CGPoint) {
        collapseWorkItem?.cancel()
        stopSettling()

        wasExpandedOnTouch = isExpanded
        if !isExpanded {
            setExpanded(true)
        }

        dragStartY = location.y
        dragStartPosition = position
        didDrag = false
        samples = [(CACurrentMediaTime(), location.y)]
    }

    func endDrag(at location: CGPoint) {
        if didDrag {
            let thrownPosition = position + releaseVelocity * Constants.throwTime
            settle(to: clamped(thrownPosition), collapseAfter: Constants.collapseDelay)
        } else if wasExpandedOnTouch {
            // A tap on a name selects it
            let markerY = convert(listView.center, from: contentView).y
            let tappedPosition = position + (location.y - markerY) / Constants.rowHeight
            settle(to: clamped(tappedPosition), collapseAfter: Constants.collapseDelay)
        } else {
            settle(to: nearestRow, collapseAfter: Constants.tapCollapseDelay)
        }
    }

    /// Rows per second at the moment the finger left the screen
    var releaseVelocity: CGFloat {
        guard let first = samples.first, let last = samples.last,
              last.time > first.time,
              CACurrentMediaTime() - last.time < Constants.velocityMaxAge else {
            return 0.0
        }

        return -(last.y - first.y) / CGFloat(last.time - first.time) / Constants.rowHeight
    }

    func rubberBanded(_ position: CGFloat) -> CGFloat {
        let last = CGFloat(lastRow)

        if position < 0.0 {
            return position * Constants.rubberBandFactor
        } else if position > last {
            return last + (position - last) * Constants.rubberBandFactor
        }

        return position
    }

    func clamped(_ position: CGFloat) -> Int {
        return min(max(Int(position.rounded()), 0), lastRow)
    }

    var nearestRow: Int {
        return clamped(position)
    }

}

// MARK: - Settling
private extension PresetWheelView {

    func settle(to index: Int, collapseAfter delay: TimeInterval) {
        targetIndex = index
        collapseDelay = delay

        guard displayLink == nil else { return }

        let displayLink = CADisplayLink(target: self, selector: #selector(didStepSettling))
        displayLink.add(to: .main, forMode: .common)
        self.displayLink = displayLink
    }

    func stopSettling() {
        displayLink?.invalidate()
        displayLink = nil
        targetIndex = nil
    }

    @objc func didStepSettling(_ displayLink: CADisplayLink) {
        guard let targetIndex = targetIndex else {
            stopSettling()
            return
        }

        let target = CGFloat(targetIndex)
        position += (target - position) * CGFloat(1.0 - exp(-displayLink.duration / Constants.settleTimeConstant))

        if abs(target - position) < Constants.settleThreshold {
            position = target
            stopSettling()
            didSettle()
        }

        updateRows()
    }

    func didSettle() {
        selectHighlightedRow()

        if isSelecting {
            isSelecting = false
            onSelectionEnd?()
        }

        let workItem = DispatchWorkItem { [weak self] in
            self?.setExpanded(false)
        }

        collapseWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + collapseDelay, execute: workItem)
    }

    func scheduleSelection() {
        selectionWorkItem?.cancel()

        let workItem = DispatchWorkItem { [weak self] in
            self?.selectHighlightedRow()
        }

        selectionWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.selectionDelay, execute: workItem)
    }

    func selectHighlightedRow() {
        selectionWorkItem?.cancel()

        guard highlightedIndex != selectedIndex else { return }

        selectedIndex = highlightedIndex
        isSelecting = true
        onSelect?(selectedIndex)
    }

    func setExpanded(_ isExpanded: Bool) {
        guard isExpanded != self.isExpanded else { return }

        self.isExpanded = isExpanded
        onExpandedChange?(isExpanded)

        if isExpanded {
            position = CGFloat(selectedIndex)
            updateRows()
        }

        UIView.animate(withDuration: isExpanded ? 0.4 : 0.2,
                       delay: 0.0,
                       usingSpringWithDamping: isExpanded ? 0.75 : 1.0,
                       initialSpringVelocity: 0.0,
                       options: [.beginFromCurrentState, .allowUserInteraction]) {
            self.contentView.alpha = isExpanded ? 1.0 : 0.0
            self.contentView.transform = isExpanded ? .identity : CGAffineTransform(translationX: Constants.expandOffset, y: 0.0)
        }
    }

}

// MARK: - Rows
private extension PresetWheelView {

    func rebuildRows(with props: PresetWheelViewProps) {
        rowLabels.forEach({ $0.removeFromSuperview() })

        rowLabels = props.names.enumerated().map { index, name in
            let label = UILabel()
            label.text = name.uppercased(with: .current)
            label.textColor = .white
            // The widest state of the row: the mark must not move with the wheel
            label.font = .touchSans(weight: .bold, size: Constants.fontSize)
            listView.addSubview(label)

            if props.lockedIndexes.contains(index) {
                let badgeView = PaywallBadgeView(text: Constants.badgeText, style: .filled, fontSize: Constants.badgeFontSize)
                label.addSubview(badgeView)
                badgeView.ezl.centerYToSuperview()
                badgeView.ezl.leadingToSuperview(offset: label.intrinsicContentSize.width + Constants.badgeOffset)
            }

            return label
        }
    }

    /// The rows are moved with transforms on every frame of the wheel, so
    /// they are laid out with frames: all of them sit on the marker line
    func layoutRows() {
        let rowFrame = CGRect(x: 0.0,
                              y: (listView.bounds.height - Constants.rowHeight) / 2.0,
                              width: listView.bounds.width,
                              height: Constants.rowHeight)

        rowLabels.forEach { label in
            label.transform = .identity
            label.frame = rowFrame
        }

        updateRows()
    }

    func updateRows() {
        let nearestRow = self.nearestRow

        if nearestRow != highlightedIndex {
            highlightedIndex = nearestRow

            if isExpanded {
                TapticEngineGenerator.generateFeedback(.light)
                pulseMarker()
                scheduleSelection()
            }
        }

        for (index, label) in rowLabels.enumerated() {
            let distance = CGFloat(index) - position
            let isHighlighted = index == nearestRow

            label.transform = CGAffineTransform(translationX: 0.0, y: distance * Constants.rowHeight)
            label.alpha = isHighlighted ? 1.0 : max(0.0, 0.78 - (abs(distance) - 0.5) * 0.45)
            label.font = .touchSans(weight: isHighlighted ? .bold : .regular, size: Constants.fontSize)
        }
    }

    func pulseMarker() {
        markerView.transform = CGAffineTransform(scaleX: 1.7, y: 1.7)

        UIView.animate(withDuration: 0.15, delay: 0.0, options: [.beginFromCurrentState, .curveEaseOut]) {
            self.markerView.transform = .identity
        }
    }

}

// MARK: - Setup
private extension PresetWheelView {

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        contentView.alpha = 0.0
        contentView.transform = CGAffineTransform(translationX: Constants.expandOffset, y: 0.0)
        contentView.isUserInteractionEnabled = false
        // The collapsed preset cell stays the accessible control
        contentView.accessibilityElementsHidden = true

        titleLabel.font = .touchSans(weight: .bold, size: 12.0)
        titleLabel.textColor = .gray

        markerView.backgroundColor = UIColor.Control.yellow
        markerView.layer.cornerRadius = Constants.markerSize.height / 2.0

        listMaskLayer.colors = [UIColor.clear, UIColor.black, UIColor.black, UIColor.clear].map({ $0.cgColor })
        listMaskLayer.locations = [0.04, 0.34, 0.66, 0.96]
        listView.layer.mask = listMaskLayer

        let pressRecognizer = UILongPressGestureRecognizer(target: self, action: #selector(didPress))
        pressRecognizer.minimumPressDuration = 0.0
        addGestureRecognizer(pressRecognizer)
    }

    func setupSubviews() {
        addSubview(contentView)

        contentView.addSubview(titleLabel)
        contentView.addSubview(markerView)
        contentView.addSubview(listView)
    }

    func setupLayout() {
        contentView.ezl.verticalToSuperview()
        contentView.ezl.centerXToSuperview()

        titleLabel.ezl.centerYToSuperview()
        titleLabel.ezl.leadingToSuperview()

        markerView.ezl.centerYToSuperview()
        markerView.ezl.leadingToTrailing(of: titleLabel, offset: Constants.markerOffset)
        markerView.ezl.size(Constants.markerSize)

        listView.ezl.verticalToSuperview()
        listView.ezl.leadingToTrailing(of: markerView, offset: Constants.listOffset)
        listView.ezl.trailingToSuperview()
        listView.ezl.width(Constants.listWidth)
    }

}
