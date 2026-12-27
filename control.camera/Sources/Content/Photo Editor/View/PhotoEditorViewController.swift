//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorViewController.swift
//  control.camera
//

import EZLayout
import UIKit

final class PhotoEditorViewController: BaseViewController {

    // MARK: - Injected

    var output: PhotoEditorViewOutput!

    // MARK: - UI Elements

    let previewView = PipelinePreviewView()
    private let placeholderImageView = UIImageView()
    private let titleStackView = UIStackView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let undoButton = UIButton(type: .system)
    private let redoButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)
    private let pageView = PhotoEditorPageView()
    private lazy var boardView = ControlBoardView(firstPageView: pageView, controlRowsCount: Constants.controlRowsCount)
    private let originalImageView = UIImageView()
    private let originalLabel = UILabel()
    private let saveButton = BounceButton()
    private let savingRingView = SavingRingView()
    private let savingHintView = HintView()
    private let presetWheelView = PresetWheelView()
    private let cropView = PhotoEditorCropView()
    private let cropDockView = UIView()
    private let cropControlView = UIView()
    private let resetButton = UIButton(type: .system)
    private let doneButton = BounceButton()

    // MARK: - Private variables

    /// The size the photo is drawn for
    private var photoSize = CGSize.zero
    private weak var adjustedControlView: UIView?
    private var isArrangeModeActive = false
    private var isComparing = false

    /// The wheel starts where the home gesture does
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        return presetWheelView.isExpanded ? .bottom : []
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        setupSubviews()
        setupLayout()

        output.onViewDidLoad()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        // The board lays itself out after the screen
        boardView.layoutIfNeeded()
        updatePhotoSizeIfNeeded()
    }

    override func accessibilityPerformEscape() -> Bool {
        output.onCloseButtonTap()
        return true
    }

}

// MARK: - PhotoEditorViewInput
extension PhotoEditorViewController: PhotoEditorViewInput {

    func setup(with props: PhotoEditorViewProps) {
        titleLabel.text = props.title
        subtitleLabel.text = props.subtitle
        pageView.setup(with: props)
        isComparing = props.isComparing

        setButton(undoButton, enabled: props.isUndoEnabled)
        setButton(redoButton, enabled: props.isRedoEnabled)
        setButton(closeButton, enabled: props.isCloseEnabled)
        setSaving(props.isSaving)

        setCropping(aspectRatio: props.cropAspectRatio)
        originalImageView.isUserInteractionEnabled = props.isOriginalEnabled
        presetWheelView.isUserInteractionEnabled = props.presetWheel != nil
        props.presetWheel.map(presetWheelView.setup)

        saveButton.isEnabled = props.isSaveEnabled
        saveButton.backgroundColor = props.isSaveEnabled ? UIColor.Control.yellow : Constants.inactiveSaveColor
        saveButton.borderColor = props.isSaveEnabled ? Constants.saveRingColor : Constants.inactiveSaveRingColor
    }

    func setupControls(with sections: [CollectionSectionModel]) {
        boardView.setup(with: sections)

        // Any photo can be under the controls
        children.compactMap({ $0 as? BaseSwitchControlViewController })
            .forEach({ $0.setBacking(alpha: Constants.controlBackingAlpha) })
    }

    func setupCropControl(_ controlView: UIView) {
        cropControlView.addSubview(controlView)
        controlView.ezl.edgesToSuperview(insets: .uniform(Constants.controlInset))
    }

    func setArrangeMode(active: Bool) {
        isArrangeModeActive = active
        boardView.setArrangeMode(active: active)
        // The trash takes its place
        updateSaveButtonVisibility()
    }

    func expandPresetWheel() {
        presetWheelView.expand()
    }

    func setupDock(with sections: [CollectionSectionModel]) {
        boardView.setupDock(with: sections)
    }

    func setPlaceholder(_ image: UIImage?) {
        placeholderImageView.image = image
        placeholderImageView.isHidden = image == nil
    }

    func setOriginalThumbnail(_ image: UIImage?) {
        originalImageView.image = image
        originalImageView.isHidden = image == nil
    }

    func showControl(at index: Int) {
        boardView.showControl(at: index)
    }

}

// MARK: - SwitchControlContainer
extension PhotoEditorViewController: SwitchControlContainer {

    func setAdjusting(_ isAdjusting: Bool, controlView: UIView) {
        // The previous dial comes to rest while the next one is already turned
        guard isAdjusting || controlView === adjustedControlView else { return }

        adjustedControlView = isAdjusting ? controlView : nil
        boardView.setAdjusting(isAdjusting, controlView: controlView)
        output.onAdjustingChange(isAdjusting)
    }

}

// MARK: - Private
private extension PhotoEditorViewController {

    enum Constants {
        static let controlRowsCount = 3
        static let controlBackingAlpha: CGFloat = 0.5
        /// As the cells of the board have it
        static let controlInset: CGFloat = 5.0
        static let columnsCount: CGFloat = 3.0
        static let cropFadeDuration: TimeInterval = 0.2
        static let resetButtonSize = CGSize(width: 102.0, height: 44.0)

        static let horizontalInset: CGFloat = 18.5
        static let minimumTopOffset: CGFloat = 12.0
        static let titleSpacing: CGFloat = 3.0
        static let fontSize: CGFloat = 12.0

        static let buttonSize = CGSize(width: 44.0, height: 44.0)
        static let buttonCornerRadius: CGFloat = 10.0
        static let buttonBorderWidth: CGFloat = 1.0
        static let buttonBorderAlpha: CGFloat = 0.2
        static let disabledButtonAlpha: CGFloat = 0.35
        static let redoButtonOffset: CGFloat = -16.0
        static let undoButtonOffset: CGFloat = -8.0

        /// The tallest camera photo takes the whole width
        static let photoAspectRatio: CGFloat = 3.0 / 4.0
        static let yieldingPriority = UILayoutPriority.defaultHigh

        static let originalSize = CGSize(width: 80.0, height: 80.0)
        static let originalLabelHeight: CGFloat = 24.0
        static let minimumScaleFactor: CGFloat = 0.7
        static let originalLabelAlpha: CGFloat = 0.55
        static let originalHoldDuration: TimeInterval = 0.18

        static let saveButtonSize = CGSize(width: 66.0, height: 66.0)
        /// The title stays inside of the ring
        static let saveTitleInset: CGFloat = 5.0
        static let savingBoardAlpha: CGFloat = 0.15
        static let savingFadeDuration: TimeInterval = 0.2
        static let savingHintOffset: CGFloat = 10.0
        static let saveRingWidth: CGFloat = 4.0
        static let saveFontSize: CGFloat = 14.0
        static let saveTitle = LS.Common.save
        static let savingTitle = LS.Editor.saving
        static let saveRingColor = UIColor(white: 0.92, alpha: 1.0)
        static let inactiveSaveColor = UIColor(white: 0.165, alpha: 1.0)
        static let inactiveSaveRingColor = UIColor(white: 0.42, alpha: 1.0)
        static let inactiveSaveTitleColor = UIColor(white: 0.66, alpha: 1.0)
    }

    func updatePhotoSizeIfNeeded() {
        pageView.photoTopOffset = previewView.frame.minY - boardView.frame.minY

        guard previewView.bounds.size != photoSize else { return }

        photoSize = previewView.bounds.size
        // The drawable follows the bounds of the view, it has to go first
        previewView.layoutIfNeeded()
        output.onPhotoResize(to: CGSize(width: photoSize.width * traitCollection.displayScale,
                                        height: photoSize.height * traitCollection.displayScale))
    }

    func setSaving(_ isSaving: Bool) {
        guard isSaving == savingHintView.isHidden else { return }

        savingHintView.isHidden = !isSaving
        savingRingView.setRunning(isSaving)
        saveButton.setTitle(isSaving ? nil : Constants.saveTitle, for: .normal)
        saveButton.accessibilityLabel = isSaving ? Constants.savingTitle : Constants.saveTitle
        boardView.isUserInteractionEnabled = !isSaving
        boardView.accessibilityElementsHidden = isSaving

        UIView.animate(withDuration: Constants.savingFadeDuration) {
            self.boardView.alpha = isSaving ? Constants.savingBoardAlpha : 1.0
        }

        if isSaving {
            UIAccessibility.post(notification: .announcement, argument: Constants.savingTitle)
        }
    }

    /// The board gives its place to the frame and its three buttons
    func setCropping(aspectRatio: CGFloat?) {
        let isCropping = aspectRatio != nil
        aspectRatio.map(cropView.setup)

        guard isCropping == cropView.isHidden else { return }

        cropView.isHidden = !isCropping
        cropDockView.isHidden = !isCropping
        boardView.isUserInteractionEnabled = !isCropping
        boardView.accessibilityElementsHidden = isCropping
        updateSaveButtonVisibility()

        UIView.animate(withDuration: Constants.cropFadeDuration) {
            self.boardView.alpha = isCropping ? 0.0 : 1.0
        }

        UIAccessibility.post(notification: .screenChanged, argument: isCropping ? cropDockView : nil)
    }

    func updateSaveButtonVisibility() {
        let isHidden = isArrangeModeActive || presetWheelView.isExpanded || !cropView.isHidden

        saveButton.isUserInteractionEnabled = !isHidden

        UIView.animate(withDuration: Constants.cropFadeDuration) {
            self.saveButton.alpha = isHidden ? 0.0 : 1.0
        }
    }

    func toggleCompare() {
        output.onCompareChange(!isComparing)
        UIAccessibility.post(notification: .announcement, argument: isComparing ? LS.Editor.original : LS.Editor.edited)
    }

    @objc func didTapOriginal() {
        output.onOriginalButtonTap()
    }

    @objc func didHoldOriginal(_ recognizer: UILongPressGestureRecognizer) {
        switch recognizer.state {
        case .began:
            TapticEngineGenerator.generateFeedback(.medium)
            output.onCompareChange(true)
        case .ended, .cancelled, .failed:
            output.onCompareChange(false)
        default:
            break
        }
    }

    func setupBoard() {
        boardView.isShutterHidden = true
        boardView.onControlTap = { [weak self] index in
            self?.output.didTapControl(at: index)
        }
        boardView.onControlMove = { [weak self] sourceIndex, destinationIndex in
            self?.output.didMoveControl(from: sourceIndex, to: destinationIndex)
        }
        boardView.onControlTrash = { [weak self] index in
            self?.output.didDropControlToTrash(at: index)
        }

        presetWheelView.onSelect = { [weak self] index in
            self?.output.didSelectPreset(at: index)
        }
        presetWheelView.onSelectionEnd = { [weak self] in
            self?.output.didEndPresetSelection()
        }
        presetWheelView.onExpandedChange = { [weak self] isExpanded in
            self?.setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
            self?.boardView.setDock(hidden: isExpanded)
            self?.updateSaveButtonVisibility()
        }
    }

    func setupCrop() {
        cropView.isHidden = true
        cropDockView.isHidden = true

        cropView.onChange = { [weak self] translation, scale in
            self?.output.onCropChange(translation: translation, scale: scale)
        }
        cropView.onChangeEnd = { [weak self] in
            self?.output.onCropChangeEnd()
        }

        resetButton.setTitle(LS.Common.reset, for: .normal)
        resetButton.setTitleColor(.white, for: .normal)
        resetButton.titleLabel?.font = .touchSans(weight: .regular, size: Constants.saveFontSize)
        resetButton.cornerRadius = Constants.buttonCornerRadius
        resetButton.borderWidth = Constants.buttonBorderWidth
        resetButton.borderColor = UIColor.white.withAlphaComponent(Constants.buttonBorderAlpha)
        resetButton.addAction(UIAction { [weak self] _ in
            self?.output.onCropResetButtonTap()
        }, for: .touchUpInside)

        setupRoundButton(doneButton, title: LS.Common.done) { [weak self] in
            self?.output.onCropDoneButtonTap()
        }
        doneButton.backgroundColor = UIColor.Control.yellow
        doneButton.borderColor = Constants.saveRingColor
        doneButton.accessibilityLabel = LS.Editor.cropDone
    }

    func setupRoundButton(_ button: UIButton, title: String, action: @escaping () -> Void) {
        button.setTitle(title, for: .normal)
        button.setTitleColor(.black, for: .normal)
        button.titleLabel?.font = .touchSans(weight: .bold, size: Constants.saveFontSize)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = Constants.minimumScaleFactor
        button.contentEdgeInsets = .horizontal(Constants.saveTitleInset)
        button.cornerRadius = Constants.saveButtonSize.height / 2.0
        button.borderWidth = Constants.saveRingWidth
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    }

    func setButton(_ button: UIButton, enabled: Bool) {
        button.isEnabled = enabled
        button.alpha = enabled ? 1.0 : Constants.disabledButtonAlpha
    }

    func setupUI() {
        view.backgroundColor = .black
        view.accessibilityViewIsModal = true

        placeholderImageView.contentMode = .scaleAspectFit

        titleStackView.axis = .vertical
        titleStackView.spacing = Constants.titleSpacing
        titleLabel.font = .touchSans(weight: .bold, size: Constants.fontSize)
        titleLabel.accessibilityTraits = .header
        subtitleLabel.font = .touchSans(weight: .extraLight, size: Constants.fontSize)
        [titleLabel, subtitleLabel].forEach({
            $0.textColor = .white
            $0.adjustsFontSizeToFitWidth = true
            $0.minimumScaleFactor = Constants.minimumScaleFactor
        })

        setupButton(undoButton, iconName: "arrow.uturn.backward", title: LS.Editor.undo) { [weak self] in
            self?.output.onUndoButtonTap()
        }
        setupButton(redoButton, iconName: "arrow.uturn.forward", title: LS.Editor.redo) { [weak self] in
            self?.output.onRedoButtonTap()
        }
        setupButton(closeButton, iconName: "xmark", title: LS.Editor.close) { [weak self] in
            self?.output.onCloseButtonTap()
        }

        pageView.onSettingTap = { [weak self] type in
            self?.output.onSettingTap(type)
        }
        pageView.onCompareChange = { [weak self] isComparing in
            self?.output.onCompareChange(isComparing)
        }

        setupBoard()
        setupCrop()

        let holdRecognizer = UILongPressGestureRecognizer(target: self, action: #selector(didHoldOriginal))
        holdRecognizer.minimumPressDuration = Constants.originalHoldDuration
        originalImageView.addGestureRecognizer(holdRecognizer)
        originalImageView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(didTapOriginal)))
        originalImageView.isAccessibilityElement = true
        originalImageView.accessibilityTraits = .button
        originalImageView.accessibilityLabel = LS.Editor.original
        originalImageView.accessibilityHint = LS.Editor.originalHint
        // The hold of the photo has no other way for VoiceOver
        originalImageView.accessibilityCustomActions = [
            UIAccessibilityCustomAction(name: LS.Editor.toggleOriginal) { [weak self] _ in
                self?.toggleCompare()
                return true
            }
        ]
        originalImageView.isHidden = true
        originalImageView.contentMode = .scaleAspectFill
        originalImageView.clipsToBounds = true
        originalImageView.cornerRadius = Constants.buttonCornerRadius

        originalLabel.text = LS.Editor.original
        originalLabel.textColor = .white
        originalLabel.textAlignment = .center
        originalLabel.font = .touchSans(weight: .bold, size: Constants.fontSize)
        originalLabel.adjustsFontSizeToFitWidth = true
        originalLabel.minimumScaleFactor = Constants.minimumScaleFactor
        originalLabel.backgroundColor = UIColor.black.withAlphaComponent(Constants.originalLabelAlpha)

        savingHintView.isHidden = true
        savingHintView.setup(text: Constants.savingTitle, isHighlighted: false)

        setupRoundButton(saveButton, title: Constants.saveTitle) { [weak self] in
            self?.output.onSaveButtonTap()
        }
        saveButton.setTitleColor(Constants.inactiveSaveTitleColor, for: .disabled)
    }

    func setupButton(_ button: UIButton, iconName: String, title: String, action: @escaping () -> Void) {
        button.setImage(UIImage(systemName: iconName), for: .normal)
        button.tintColor = .white
        button.cornerRadius = Constants.buttonCornerRadius
        button.borderWidth = Constants.buttonBorderWidth
        button.borderColor = UIColor.white.withAlphaComponent(Constants.buttonBorderAlpha)
        button.accessibilityLabel = title
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    }

    func setupSubviews() {
        view.addSubview(previewView)
        view.addSubview(placeholderImageView)
        view.addSubview(boardView)
        boardView.firstPageDockView.addSubview(originalImageView)
        originalImageView.addSubview(originalLabel)
        view.addSubview(saveButton)
        view.addSubview(savingRingView)
        view.addSubview(savingHintView)
        view.addSubview(presetWheelView)
        view.addSubview(cropView)
        view.addSubview(cropDockView)
        cropDockView.addSubview(resetButton)
        cropDockView.addSubview(doneButton)
        cropDockView.addSubview(cropControlView)
        view.addSubview(titleStackView)
        titleStackView.addArrangedSubview(titleLabel)
        titleStackView.addArrangedSubview(subtitleLabel)
        view.addSubview(undoButton)
        view.addSubview(redoButton)
        view.addSubview(closeButton)
    }

    func setupLayout() {
        // Some screens have no safe area at the top
        closeButton.ezl.topToSuperview(offset: Constants.minimumTopOffset, relation: .greaterThanOrEqual)
        closeButton.ezl.topToSuperview(relation: .greaterThanOrEqual, usingSafeArea: true)
        closeButton.ezl.topToSuperview(priority: .defaultHigh, usingSafeArea: true)
        closeButton.ezl.trailingToSuperview(offset: Constants.horizontalInset, usingSafeArea: true)

        redoButton.ezl.centerY(to: closeButton)
        redoButton.ezl.trailingToLeading(of: closeButton, offset: Constants.redoButtonOffset)

        undoButton.ezl.centerY(to: closeButton)
        undoButton.ezl.trailingToLeading(of: redoButton, offset: Constants.undoButtonOffset)

        [undoButton, redoButton, closeButton].forEach({ $0.ezl.size(Constants.buttonSize) })

        titleStackView.ezl.centerY(to: closeButton)
        titleStackView.ezl.leadingToSuperview(offset: Constants.horizontalInset, usingSafeArea: true)
        titleStackView.ezl.trailingToLeading(of: undoButton,
                                             offset: -Constants.horizontalInset,
                                             relation: .lessThanOrEqual)

        boardView.ezl.topToBottom(of: closeButton)
        boardView.ezl.edgesToSuperview(excluding: .top, usingSafeArea: true)

        // The controls take the lower rows, so the photo stands on the bottom of the pages
        previewView.ezl.leading(to: boardView)
        previewView.ezl.trailing(to: boardView)
        previewView.ezl.bottom(to: boardView.pagerView)
        previewView.ezl.top(to: boardView, relation: .greaterThanOrEqual)
        previewView.ezl.aspectRatio(Constants.photoAspectRatio, priority: Constants.yieldingPriority)
        placeholderImageView.ezl.edges(to: previewView)

        originalImageView.ezl.centerInSuperview()
        originalImageView.ezl.size(Constants.originalSize)
        originalLabel.ezl.edgesToSuperview(excluding: .top)
        originalLabel.ezl.height(Constants.originalLabelHeight)

        saveButton.ezl.center(in: boardView.dockView)
        saveButton.ezl.size(Constants.saveButtonSize)
        savingRingView.ezl.edges(to: saveButton)

        presetWheelView.ezl.edges(to: boardView.dockView)

        cropView.ezl.edges(to: previewView)
        cropDockView.ezl.edges(to: boardView.dockView)

        // The same three places as in the dock
        resetButton.ezl.centerX(to: boardView.firstPageDockView)
        resetButton.ezl.centerYToSuperview()
        resetButton.ezl.size(Constants.resetButtonSize)
        doneButton.ezl.centerInSuperview()
        doneButton.ezl.size(Constants.saveButtonSize)
        cropControlView.ezl.edgesToSuperview(excluding: .left)
        cropControlView.ezl.widthToSuperview(multiplier: 1.0 / Constants.columnsCount)

        savingHintView.ezl.centerX(to: previewView)
        savingHintView.ezl.top(to: previewView, offset: Constants.savingHintOffset)
    }

}
