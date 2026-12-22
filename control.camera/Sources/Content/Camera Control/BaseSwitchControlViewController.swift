//
//  BaseSwitchControlViewController.swift
//  control.camera
//

import EZLayout
import UIKit

/// The parts that every control has: the frame, the lines, the title and the arrange button.
/// The setup methods are called in `viewDidLoad`, subclasses add their own parts to them
class BaseSwitchControlViewController: BaseViewController {

    private enum Constants {
        static let titleFontSize: CGFloat = 16.0
        static let titleMinimumScaleFactor: CGFloat = 0.7
        static let titleNumberOfLines = 2
        static let titleInset: CGFloat = 2.0
        static let titleMinimumTopOffset: CGFloat = 4.0
        static let minimumSideInset: CGFloat = 2.0
        static let arrangeButtonSize = CGSize(width: 22.0, height: 22.0)
        static let arrangeButtonOffset: CGFloat = 1.0
        static let yieldingPriority = UILayoutPriority(999)
    }

    /// The title is right above the center of the control, the value is right below it
    static let centerSpacing: CGFloat = 2.0

    // MARK: - UI Elements

    /// Has to stay the first image of the view: the highlight and the PRO badge look for it there
    let frameImageView = UIImageView(image: UIImage(named: "Control Background (no lines)"))
    let linesImageView = UIImageView(image: UIImage(named: "Control Interactive Lines"))
    let switchNameLabel = UILabel()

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

    // MARK: - Setup

    func setupUI() {
        [frameImageView, linesImageView].forEach({
            $0.contentMode = .scaleAspectFit
            $0.clipsToBounds = true
        })

        setupLabel(switchNameLabel)
        switchNameLabel.numberOfLines = Constants.titleNumberOfLines
        switchNameLabel.adjustsFontSizeToFitWidth = true
        switchNameLabel.minimumScaleFactor = Constants.titleMinimumScaleFactor

        arrangeButton.isHidden = true
        arrangeButton.contentHorizontalAlignment = .fill
        arrangeButton.contentVerticalAlignment = .fill
        arrangeButton.setImage(UIImage(named: "Exchange Module Button"), for: .normal)
    }

    func setupSubviews() {
        view.addSubview(frameImageView)
        view.addSubview(linesImageView)
        view.addSubview(switchNameLabel)
        view.addSubview(arrangeButton)
    }

    func setupLayout() {
        frameImageView.ezl.topToSuperview(offset: frameVerticalInset)
        frameImageView.ezl.bottomToSuperview(offset: -frameVerticalInset)
        frameImageView.ezl.centerXToSuperview()
        frameImageView.ezl.leading(to: view, offset: Constants.minimumSideInset, relation: .greaterThanOrEqual)
        frameImageView.ezl.aspectRatio(1.0, priority: Constants.yieldingPriority)

        linesImageView.ezl.edges(to: frameImageView)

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
    }

    func pinToFrameSides(_ label: UILabel) {
        label.ezl.leading(to: frameImageView, offset: Constants.titleInset)
        label.ezl.trailing(to: frameImageView, offset: -Constants.titleInset)
    }

}
