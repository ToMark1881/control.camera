//
//  ShootPageView.swift
//  control.camera
//

import EZLayout
import UIKit

/// The leftmost page of the camera pager: no controls over the frame,
/// only a scrollable strip with the current value of every setting
final class ShootPageView: UIView {

    private enum Constants {
        static let stripHeight: CGFloat = 52.0
        static let stripMargins = UIEdgeInsets.uniform(5.0)
        static let stripInset: CGFloat = 14.0
        static let itemSpacing: CGFloat = 4.0
        static let scrimHeight: CGFloat = 89.0
        static let scrimAlpha: CGFloat = 0.64

        static let holdDuration: TimeInterval = 0.5
        static let reticleSize: CGFloat = 80.0
        static let reticleCornerRadius: CGFloat = 10.0
        static let reticleBorderWidth: CGFloat = 1.5
        static let reticleAppearScale: CGFloat = 1.5
        static let reticleAppearDuration: TimeInterval = 0.25
        static let reticleBlinkDuration: TimeInterval = 0.5
        static let reticleBlinkAlpha: CGFloat = 0.35
        static let reticleRestAlpha: CGFloat = 0.6
        static let reticleRestDelay: TimeInterval = 1.0
        static let lockBadgeOffset: CGFloat = 16.0
        static let lockBadgeInsets = UIEdgeInsets(top: 3.0, left: 8.0, bottom: 3.0, right: 8.0)
        static let lockBadgeCornerRadius: CGFloat = 5.0
        static let lockBadgeFontSize: CGFloat = 10.0
    }

    /// The user tapped a setting of the strip
    var onSelect: ((ControlType) -> Void)?
    /// The user tapped the days left of the trial
    var onTrialTap: (() -> Void)?
    /// The user tapped the page outside the strip, the point is in the page coordinates
    var onFrameTap: ((CGPoint) -> Void)?
    /// The same for a long press
    var onFrameHold: ((CGPoint) -> Void)?
    var onFrameHoldEnd: (() -> Void)?

    // MARK: - UI Elements

    private let scrimView = UIView()
    private let scrimLayer = CAGradientLayer()
    private let stripScrollView = ShootStripScrollView()
    private let itemsStackView = UIStackView()
    private let reticleView = UIView()
    private let lockBadgeView = UIView()
    private let lockBadgeLabel = UILabel()

    // MARK: - Private variables

    private lazy var tapRecognizer = UITapGestureRecognizer(target: self, action: #selector(didTapFrame))
    private lazy var holdRecognizer = UILongPressGestureRecognizer(target: self, action: #selector(didHoldFrame))

    private var itemViews = [ShootSettingItemView]()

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

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        scrimLayer.frame = scrimView.bounds
        CATransaction.commit()
    }

    func setup(with props: [ShootSettingViewProps]) {
        // Values change on every drum tick: the views are rebuilt only
        // when the set of settings itself changes
        if props.map({ $0.type }) != itemViews.map({ $0.type }) {
            rebuildItems(for: props)
        }

        zip(itemViews, props).forEach({ $0.setup(with: $1) })
    }

    /// - Parameter point: in the page coordinates, nil hides the indicator
    func setFocusIndicator(at point: CGPoint?, isLocked: Bool) {
        reticleView.layer.removeAllAnimations()
        lockBadgeView.isHidden = !isLocked

        guard let point = point else {
            reticleView.isHidden = true
            return
        }

        reticleView.center = point
        reticleView.isHidden = false
        reticleView.alpha = 1.0
        reticleView.transform = .identity

        playReticleAnimation(isLocked: isLocked)
    }

}

extension ShootPageView: UIGestureRecognizerDelegate {

    /// The strip handles its own touches
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        return touch.view?.isDescendant(of: stripScrollView) != true
    }

}

private extension ShootPageView {

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        backgroundColor = .clear

        scrimView.isUserInteractionEnabled = false
        scrimLayer.colors = [UIColor.black.withAlphaComponent(Constants.scrimAlpha).cgColor,
                             UIColor.clear.cgColor]

        stripScrollView.showsHorizontalScrollIndicator = false
        stripScrollView.alwaysBounceHorizontal = true
        stripScrollView.contentInsetAdjustmentBehavior = .never
        stripScrollView.contentInset = .horizontal(Constants.stripInset)

        itemsStackView.axis = .horizontal
        itemsStackView.spacing = Constants.itemSpacing

        // The reticle follows the finger, so it is placed by its center
        reticleView.frame = CGRect(origin: .zero,
                                   size: CGSize(width: Constants.reticleSize, height: Constants.reticleSize))
        reticleView.isUserInteractionEnabled = false
        reticleView.isHidden = true
        reticleView.layer.cornerRadius = Constants.reticleCornerRadius
        reticleView.layer.borderWidth = Constants.reticleBorderWidth
        reticleView.layer.borderColor = UIColor.Control.yellow.cgColor

        lockBadgeView.isUserInteractionEnabled = false
        lockBadgeView.isHidden = true
        lockBadgeView.backgroundColor = UIColor.Control.yellow
        lockBadgeView.layer.cornerRadius = Constants.lockBadgeCornerRadius

        lockBadgeLabel.text = LS.Camera.focusLock
        lockBadgeLabel.font = .touchSans(weight: .bold, size: Constants.lockBadgeFontSize)
        lockBadgeLabel.textColor = .black

        holdRecognizer.minimumPressDuration = Constants.holdDuration
        tapRecognizer.delegate = self
        holdRecognizer.delegate = self
        addGestureRecognizer(tapRecognizer)
        addGestureRecognizer(holdRecognizer)
    }

    func setupSubviews() {
        addSubview(scrimView)
        scrimView.layer.addSublayer(scrimLayer)

        addSubview(stripScrollView)
        stripScrollView.addSubview(itemsStackView)

        addSubview(reticleView)

        addSubview(lockBadgeView)
        lockBadgeView.addSubview(lockBadgeLabel)
    }

    func setupLayout() {
        scrimView.ezl.edgesToSuperview(excluding: .bottom)
        scrimView.ezl.height(Constants.scrimHeight)

        stripScrollView.ezl.edgesToSuperview(excluding: .bottom, insets: Constants.stripMargins)
        stripScrollView.ezl.height(Constants.stripHeight)

        itemsStackView.ezl.edgesToSuperview()
        itemsStackView.ezl.heightToSuperview()

        lockBadgeView.ezl.topToBottom(of: stripScrollView, offset: Constants.lockBadgeOffset)
        lockBadgeView.ezl.centerXToSuperview()

        lockBadgeLabel.ezl.edgesToSuperview(insets: Constants.lockBadgeInsets)
    }

    @objc func didTapFrame(_ recognizer: UITapGestureRecognizer) {
        onFrameTap?(recognizer.location(in: self))
    }

    @objc func didHoldFrame(_ recognizer: UILongPressGestureRecognizer) {
        switch recognizer.state {
        case .began:
            TapticEngineGenerator.generateFeedback(.medium)
            onFrameHold?(recognizer.location(in: self))
        case .ended, .cancelled, .failed:
            onFrameHoldEnd?()
        default:
            break
        }
    }

    /// The reticle closes in on the point, blinks while the camera
    /// focuses and then steps back. A locked one stays bright
    func playReticleAnimation(isLocked: Bool) {
        let restAlpha = isLocked ? 1.0 : Constants.reticleRestAlpha

        guard !UIAccessibility.isReduceMotionEnabled else {
            reticleView.alpha = restAlpha
            return
        }

        reticleView.alpha = 0.0
        reticleView.transform = CGAffineTransform(scaleX: Constants.reticleAppearScale,
                                                  y: Constants.reticleAppearScale)

        UIView.animate(withDuration: Constants.reticleAppearDuration, delay: 0.0, options: .curveEaseOut) {
            self.reticleView.alpha = 1.0
            self.reticleView.transform = .identity
        } completion: { isFinished in
            guard isFinished else { return }

            UIView.animateKeyframes(withDuration: Constants.reticleBlinkDuration, delay: 0.0) {
                UIView.addKeyframe(withRelativeStartTime: 0.0, relativeDuration: 0.5) {
                    self.reticleView.alpha = Constants.reticleBlinkAlpha
                }
                UIView.addKeyframe(withRelativeStartTime: 0.5, relativeDuration: 0.5) {
                    self.reticleView.alpha = 1.0
                }
            } completion: { isFinished in
                guard isFinished else { return }

                UIView.animate(withDuration: Constants.reticleAppearDuration, delay: Constants.reticleRestDelay) {
                    self.reticleView.alpha = restAlpha
                }
            }
        }
    }

    func rebuildItems(for props: [ShootSettingViewProps]) {
        itemViews.forEach({ $0.removeFromSuperview() })

        itemViews = props.map { props in
            let itemView = ShootSettingItemView(type: props.type)
            itemView.addAction(UIAction { [weak self] _ in
                if let type = props.type {
                    self?.onSelect?(type)
                } else {
                    self?.onTrialTap?()
                }
            }, for: .touchUpInside)

            return itemView
        }

        itemViews.forEach({ itemsStackView.addArrangedSubview($0) })
    }

}

/// A drag that starts on a setting scrolls the strip: by default a scroll
/// view never takes a touch over from a UIControl other than a button
private final class ShootStripScrollView: UIScrollView {

    override func touchesShouldCancel(in view: UIView) -> Bool {
        return true
    }

}

/// A setting of the strip: its name over its current value
private final class ShootSettingItemView: UIControl {

    private enum Constants {
        static let minWidth: CGFloat = 44.0
        static let horizontalInset: CGFloat = 8.0
        static let labelsSpacing: CGFloat = 4.0
        static let titleFontSize: CGFloat = 10.0
        static let valueFontSize: CGFloat = 12.0
        static let dimmedAlpha: CGFloat = 0.6
        static let titleAlpha: CGFloat = 0.7
        static let highlightedAlpha: CGFloat = 0.4
    }

    let type: ControlType?

    // MARK: - UI Elements

    private let titleLabel = UILabel()
    private let valueLabel = UILabel()
    private let labelsStackView = UIStackView()

    override var isHighlighted: Bool {
        didSet {
            alpha = isHighlighted ? Constants.highlightedAlpha : 1.0
        }
    }

    init(type: ControlType?) {
        self.type = type
        super.init(frame: .zero)

        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setup(with props: ShootSettingViewProps) {
        titleLabel.text = props.title
        valueLabel.text = props.value
        valueLabel.textColor = props.isHighlighted
            ? UIColor.Control.yellow
            : UIColor.white.withAlphaComponent(props.isDefault ? Constants.dimmedAlpha : 1.0)

        accessibilityLabel = props.title
        accessibilityValue = props.value
    }

    private func setupAppearance() {
        isAccessibilityElement = true
        accessibilityTraits = .button

        titleLabel.font = .touchSans(weight: .bold, size: Constants.titleFontSize)
        titleLabel.textColor = UIColor.white.withAlphaComponent(Constants.titleAlpha)

        valueLabel.font = .touchSans(weight: .extraLight, size: Constants.valueFontSize)

        labelsStackView.axis = .vertical
        labelsStackView.alignment = .center
        labelsStackView.spacing = Constants.labelsSpacing
        labelsStackView.isUserInteractionEnabled = false
    }

    private func setupSubviews() {
        addSubview(labelsStackView)

        labelsStackView.addArrangedSubview(titleLabel)
        labelsStackView.addArrangedSubview(valueLabel)
    }

    private func setupLayout() {
        ezl.width(min: Constants.minWidth)

        labelsStackView.ezl.centerYToSuperview()
        labelsStackView.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))
    }

}
