//  VIPER Template created by Vladyslav Vdovychenko
//
//  FeedbackViewController.swift
//  control.camera
//

import EZLayout
import UIKit

/// The sheet over the camera that asks whether the user is satisfied
/// with the app and, if not, what is wrong
final class FeedbackViewController: BaseViewController {

    // MARK: - Injected

    var output: FeedbackViewOutput!

    // MARK: - UI Elements

    private let contentScrollView = UIScrollView()
    private let contentView = UIView()
    private let titleLabel = UILabel()
    private let closeButton = UIButton(type: .system)
    private let contentStackView = UIStackView()
    private let subtitleLabel = UILabel()
    private let answersStackView = UIStackView()
    private let yesButton = FeedbackOptionButton(title: LS.Feedback.yes, fontSize: 16.0)
    private let noButton = FeedbackOptionButton(title: LS.Feedback.no, fontSize: 16.0)
    private let reasonsStackView = UIStackView()
    private let sendButton = ControlCameraButton()

    // MARK: - Private variables

    private var reasonButtons = [FeedbackOptionButton]()

    /// The height the sheet needs to show the whole content
    var preferredSheetHeight: CGFloat {
        // The content is as wide as the safe area: a side system bar makes it narrower
        let width = view.bounds.inset(by: view.safeAreaInsets).width
        let targetSize = CGSize(width: width, height: UIView.layoutFittingCompressedSize.height)

        return contentView.systemLayoutSizeFitting(targetSize,
                                                   withHorizontalFittingPriority: .required,
                                                   verticalFittingPriority: .fittingSizeLevel).height
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        setupSubviews()
        setupLayout()

        output.onViewDidLoad()
    }

}

// MARK: - FeedbackViewInput
extension FeedbackViewController: FeedbackViewInput {

    func setup(with props: FeedbackViewProps) {
        let isAskingForReasons = props.reasons != nil
        let isStepChanged = isAskingForReasons == reasonsStackView.isHidden

        titleLabel.text = props.title
        subtitleLabel.text = props.subtitle
        answersStackView.isHidden = isAskingForReasons
        reasonsStackView.isHidden = !isAskingForReasons
        sendButton.isHidden = !isAskingForReasons
        sendButton.isEnabled = props.isSendEnabled
        sendButton.alpha = props.isSendEnabled ? 1.0 : Constants.disabledAlpha
        setupReasons(with: props.reasons ?? [])

        if isStepChanged {
            resizeSheet(isAskingForReasons: isAskingForReasons)
            UIAccessibility.post(notification: .screenChanged, argument: titleLabel)
        }
    }

}

// MARK: - UIAdaptivePresentationControllerDelegate
extension FeedbackViewController: UIAdaptivePresentationControllerDelegate {

    /// Only for a swipe, not for the buttons
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        output.onDismissed()
    }

}

// MARK: - Private
private extension FeedbackViewController {

    enum Constants {
        static let backgroundColor = UIColor(white: 0.08, alpha: 1.0)
        static let horizontalInset: CGFloat = 18.5
        static let topOffset: CGFloat = 12.0
        static let bottomOffset: CGFloat = -8.0
        static let tapTargetSize = CGSize(width: 44.0, height: 44.0)
        /// The cross itself ends where the content does
        static let closeTrailingOffset: CGFloat = 4.5
        static let closeIconSize: CGFloat = 14.0
        static let subtitleTopOffset: CGFloat = 8.0
        static let subtitleBottomSpacing: CGFloat = 22.0
        static let subtitleAlpha: CGFloat = 0.7
        static let answersSpacing: CGFloat = 12.0
        static let buttonHeight: CGFloat = 56.0
        static let reasonsInRow = 3
        static let reasonsSpacing: CGFloat = 10.0
        static let reasonHeight: CGFloat = 84.0
        static let reasonsBottomSpacing: CGFloat = 20.0
        static let disabledAlpha: CGFloat = 0.4
        /// A hidden arranged view gets a zero height from its stack
        static let yieldingPriority = UILayoutPriority(999)
    }

    func setupUI() {
        view.backgroundColor = Constants.backgroundColor

        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 20.0)
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header

        let closeIconConfiguration = UIImage.SymbolConfiguration(pointSize: Constants.closeIconSize, weight: .bold)
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: closeIconConfiguration), for: .normal)
        closeButton.tintColor = .white
        closeButton.accessibilityLabel = LS.Common.notNow
        closeButton.addAction(UIAction { [weak self] _ in
            self?.output.onCloseTap()
        }, for: .touchUpInside)

        contentStackView.axis = .vertical

        subtitleLabel.textColor = UIColor.white.withAlphaComponent(Constants.subtitleAlpha)
        subtitleLabel.font = .touchSans(weight: .regular, size: 14.0)
        subtitleLabel.numberOfLines = 0

        answersStackView.spacing = Constants.answersSpacing
        answersStackView.distribution = .fillEqually

        yesButton.addAction(UIAction { [weak self] _ in
            self?.output.onYesTap()
        }, for: .touchUpInside)

        noButton.addAction(UIAction { [weak self] _ in
            self?.output.onNoTap()
        }, for: .touchUpInside)

        reasonsStackView.axis = .vertical
        reasonsStackView.spacing = Constants.reasonsSpacing
        reasonsStackView.isHidden = true

        sendButton.setup(with: .accentYellow)
        sendButton.setTitle(LS.Feedback.send, for: .normal)
        sendButton.titleLabel?.font = .touchSans(weight: .bold, size: 16.0)
        sendButton.addAction(UIAction { [weak self] _ in
            self?.output.onSendTap()
        }, for: .touchUpInside)
    }

    func setupSubviews() {
        view.addSubview(contentScrollView)

        contentScrollView.addSubview(contentView)

        contentView.addSubview(titleLabel)
        contentView.addSubview(closeButton)
        contentView.addSubview(contentStackView)

        contentStackView.addArrangedSubview(subtitleLabel)
        contentStackView.addArrangedSubview(answersStackView)
        contentStackView.addArrangedSubview(reasonsStackView)
        contentStackView.addArrangedSubview(sendButton)

        answersStackView.addArrangedSubview(yesButton)
        answersStackView.addArrangedSubview(noButton)
    }

    func setupLayout() {
        contentScrollView.ezl.edgesToSuperview(usingSafeArea: true)

        contentView.ezl.edgesToSuperview()
        contentView.ezl.width(to: contentScrollView)

        titleLabel.ezl.topToSuperview(offset: Constants.topOffset)
        titleLabel.ezl.leadingToSuperview(offset: Constants.horizontalInset)
        titleLabel.ezl.trailingToLeading(of: closeButton)
        titleLabel.ezl.height(min: Constants.tapTargetSize.height)

        closeButton.ezl.topToSuperview(offset: Constants.topOffset)
        closeButton.ezl.trailingToSuperview(offset: Constants.closeTrailingOffset)
        closeButton.ezl.size(Constants.tapTargetSize)

        contentStackView.ezl.topToBottom(of: titleLabel, offset: Constants.subtitleTopOffset)
        contentStackView.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))
        contentStackView.ezl.bottomToSuperview(offset: Constants.bottomOffset)
        // Only works for the views that are already in the stack
        contentStackView.setCustomSpacing(Constants.subtitleBottomSpacing, after: subtitleLabel)
        contentStackView.setCustomSpacing(Constants.reasonsBottomSpacing, after: reasonsStackView)

        answersStackView.ezl.height(Constants.buttonHeight, priority: Constants.yieldingPriority)

        sendButton.ezl.height(Constants.buttonHeight, priority: Constants.yieldingPriority)
    }

    func setupReasons(with reasons: [FeedbackReasonViewProps]) {
        if reasonButtons.count != reasons.count {
            makeReasonButtons(count: reasons.count)
        }

        for (button, reason) in zip(reasonButtons, reasons) {
            button.setTitle(reason.title, for: .normal)
            button.isSelected = reason.isSelected
        }
    }

    func makeReasonButtons(count: Int) {
        reasonsStackView.arrangedSubviews.forEach({ $0.removeFromSuperview() })

        reasonButtons = (0..<count).map { index in
            let button = FeedbackOptionButton(fontSize: 13.0)
            button.addAction(UIAction { [weak self] _ in
                self?.output.onReasonTap(at: index)
            }, for: .touchUpInside)

            return button
        }

        for start in stride(from: 0, to: count, by: Constants.reasonsInRow) {
            let row = reasonButtons[start..<min(start + Constants.reasonsInRow, count)]
            let rowStackView = UIStackView(arrangedSubviews: Array(row))
            rowStackView.spacing = Constants.reasonsSpacing
            rowStackView.distribution = .fillEqually

            reasonsStackView.addArrangedSubview(rowStackView)
            rowStackView.ezl.height(Constants.reasonHeight, priority: Constants.yieldingPriority)
        }
    }

    func resizeSheet(isAskingForReasons: Bool) {
        guard let sheet = sheetPresentationController else { return }

        sheet.animateChanges {
            if #available(iOS 16.0, *) {
                sheet.invalidateDetents()
            } else {
                sheet.selectedDetentIdentifier = isAskingForReasons ? .large : .medium
            }
        }
    }

}
