//
//  BaseSwitchControlViewController.swift
//  control.camera
//

import EZLayout
import UIKit

/// The screen with the controls
protocol SwitchControlContainer where Self: UIViewController {
    /// The user has started or finished turning the control
    func setAdjusting(_ isAdjusting: Bool, controlView: UIView)
}

/// The parts that every control has: the frame, the lines, the title and the arrange button.
/// The setup methods are called in `viewDidLoad`, subclasses add their own parts to them
class BaseSwitchControlViewController: BaseViewController {

    private enum Constants {
        static let titleFontSize: CGFloat = 16.0
        static let labelMinimumScaleFactor: CGFloat = 0.6
        static let titleInset: CGFloat = 2.0
        static let titleMinimumTopOffset: CGFloat = 4.0
        static let minimumSideInset: CGFloat = 2.0
        static let arrangeButtonSize = CGSize(width: 22.0, height: 22.0)
        static let arrangeButtonOffset: CGFloat = 1.0
        static let yieldingPriority = UILayoutPriority(999)
        /// The corner radius drawn in the frame image and the side of that image
        static let frameCornerRadius: CGFloat = 10.0
        static let frameImageSide: CGFloat = 114.0
        static let backingFadeDuration: TimeInterval = 0.25
        static let backingAlphaStep: CGFloat = 0.02
    }

    /// The title is right above the center of the control, the value is right below it
    static let centerSpacing: CGFloat = 2.0

    // MARK: - UI Elements

    /// Keeps the white parts of the control readable over a bright preview
    private let backingView = UIView()
    /// Has to stay the first image of the view: the highlight and the PRO badge look for it there
    let frameImageView = UIImageView(image: UIImage(named: "Control Background (no lines)"))
    let linesImageView = UIImageView(image: UIImage(named: "Control Interactive Lines"))
    let drumView = ControlDrumView()
    let switchNameLabel: UILabel = TileTitleLabel()

    // MARK: - SwitchControlArrangeable

    let arrangeButton: UIButton = BounceButton()

    /// The space above and below the frame
    var frameVerticalInset: CGFloat {
        return 2.0
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        setupSubviews()
        setupLayout()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        backingView.layer.cornerRadius = Constants.frameCornerRadius * backingView.bounds.width / Constants.frameImageSide
    }

    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)

        drumView.calloutHostView = parent?.view
    }

    func setTitle(_ title: String) {
        (switchNameLabel.text, switchNameLabel.numberOfLines) = title.tileTitle
        drumView.setTitle(title)
    }

    /// Only the controls that show a value have something to mark
    func setValueHighlighted(_ isHighlighted: Bool) {}

    func setBacking(alpha: CGFloat) {
        // The preview is never still: small changes are not worth an animation
        guard abs(backingView.alpha - alpha) > Constants.backingAlphaStep else { return }

        UIView.animate(withDuration: Constants.backingFadeDuration,
                       delay: 0.0,
                       options: [.beginFromCurrentState, .allowUserInteraction, .curveLinear]) {
            self.backingView.alpha = alpha
        }
    }

    // MARK: - Setup

    func setupUI() {
        backingView.backgroundColor = .black
        backingView.alpha = 0.0
        backingView.isUserInteractionEnabled = false

        [frameImageView, linesImageView].forEach({
            $0.contentMode = .scaleAspectFit
            $0.clipsToBounds = true
        })

        setupLabel(switchNameLabel)

        drumView.restView = linesImageView
        drumView.fadingViews = [frameImageView, switchNameLabel]
        drumView.onAdjustingChange = { [weak self] isAdjusting in
            guard let self = self else { return }

            (self.parent as? SwitchControlContainer)?.setAdjusting(isAdjusting, controlView: self.view)
        }

        arrangeButton.isHidden = true
        arrangeButton.contentHorizontalAlignment = .fill
        arrangeButton.contentVerticalAlignment = .fill
        arrangeButton.setImage(UIImage(named: "Exchange Module Button"), for: .normal)
        arrangeButton.accessibilityLabel = LS.Control.replace
    }

    func setupSubviews() {
        view.addSubview(backingView)
        view.addSubview(frameImageView)
        view.addSubview(linesImageView)
        view.addSubview(drumView)
        view.addSubview(switchNameLabel)
        view.addSubview(arrangeButton)
    }

    func setupLayout() {
        frameImageView.ezl.topToSuperview(offset: frameVerticalInset)
        frameImageView.ezl.bottomToSuperview(offset: -frameVerticalInset)
        frameImageView.ezl.centerXToSuperview()
        frameImageView.ezl.leading(to: view, offset: Constants.minimumSideInset, relation: .greaterThanOrEqual)
        frameImageView.ezl.aspectRatio(1.0, priority: Constants.yieldingPriority)

        backingView.ezl.edges(to: frameImageView)
        linesImageView.ezl.edges(to: frameImageView)
        drumView.ezl.edges(to: frameImageView)

        switchNameLabel.ezl.top(to: view, offset: Constants.titleMinimumTopOffset, relation: .greaterThanOrEqual)
        switchNameLabel.ezl.bottom(to: view, view.centerYAnchor, offset: -Self.centerSpacing)
        pinToFrameSides(switchNameLabel)

        arrangeButton.ezl.centerX(to: frameImageView, frameImageView.leadingAnchor, offset: Constants.arrangeButtonOffset)
        arrangeButton.ezl.centerY(to: frameImageView, frameImageView.topAnchor, offset: Constants.arrangeButtonOffset)
        arrangeButton.ezl.size(Constants.arrangeButtonSize)
    }

    // MARK: - Labels

    func setupLabel(_ label: UILabel) {
        label.font = .touchSans(weight: .regular, size: Constants.titleFontSize)
        label.textColor = .white
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = Constants.labelMinimumScaleFactor
    }

    func pinToFrameSides(_ label: UILabel) {
        label.ezl.leading(to: frameImageView, offset: Constants.titleInset)
        label.ezl.trailing(to: frameImageView, offset: -Constants.titleInset)
    }

}

/// The tile is a bit too low for two full lines. A title that fits in one line at the smaller size is drawn in one,
/// in the middle of the height of two. It has to stand on the center of the tile like the other titles
private final class TileTitleLabel: UILabel {

    override func drawText(in rect: CGRect) {
        let width = attributedText?.size().width ?? 0.0
        let scale = rect.height / (2.0 * font.lineHeight)
        let canBeOneLine = numberOfLines > 1 && text?.contains("\n") == false
        let isShrunkToOneLine = canBeOneLine && width > rect.width && width * scale <= rect.width
        let topInset = isShrunkToOneLine ? max(rect.height - font.lineHeight, 0.0) : 0.0

        super.drawText(in: rect.inset(by: UIEdgeInsets(top: topInset, left: 0.0, bottom: 0.0, right: 0.0)))
    }

}
