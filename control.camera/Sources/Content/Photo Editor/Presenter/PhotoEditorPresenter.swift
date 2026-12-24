//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorPresenter.swift
//  control.camera
//

import ImageIO
import UIKit
import UniformTypeIdentifiers

final class PhotoEditorPresenter: BasePresenter {

    // MARK: - Injected

    weak var view: PhotoEditorViewInput!
    var router: PhotoEditorRouterInput!
    var photoIdentifier: String!
    var moduleBuilder: MainCameraModulesBuilder!
    var arrangeService: ControlArrangeService!
    var presetMapper: PresetMapper!
    var presetsStorage: PresetsStorage!
    var inputService: PhotoEditingInputService!
    var previewService: PhotoPreviewService!
    var savingService: PhotoSavingService!
    var proSubscriptionService: ProSubscriptionService!
    var analyticsService: AnalyticsService!

    weak var moduleOutput: PhotoEditorModuleOutput?

    // MARK: - MainCameraParentDisplayable

    weak var lightModuleInput: SimpleSwitchControlModuleInput?
    weak var formModuleInput: ArraySwitchControlModuleInput?
    weak var deviceModuleInput: ArraySwitchControlModuleInput?
    weak var zoomModuleInput: RangeSwitchControlModuleInput?
    weak var focusModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var exposureModuleInput: ArrayWithDefaultSwitchControlModuleInput?
    weak var isoModuleInput: ArrayWithDefaultSwitchControlModuleInput?
    weak var whiteBalanceModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var whiteBalancePresetModuleInput: ArrayWithDefaultSwitchControlModuleInput?
    weak var uiModuleInput: SimpleSwitchControlModuleInput?
    weak var libraryModuleInput: ActionSwitchControlModuleInput?
    weak var shutterButtonInput: ShutterButtonCellInput?
    weak var formatModuleInput: ArraySwitchControlModuleInput?
    weak var frameModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var borderColorModuleInput: ArraySwitchControlModuleInput?
    weak var noiseModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var contrastModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var redModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var greenModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var blueModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var blackWhiteModuleInput: SimpleSwitchControlModuleInput?
    weak var savePresetModuleInput: ActionSwitchControlModuleInput?
    weak var selectPresetModuleInput: ArraySwitchControlModuleInput?
    weak var managePresetsModuleInput: ActionSwitchControlModuleInput?
    weak var arrangeModuleInput: ActionSwitchControlModuleInput?

    var emptyModuleInputMulticast = MulticastDelegate<SwitchControlModuleInput?>()
    var shutterButtonAction: (() -> Void) = { }

    private struct WeakRecipeModuleInput {
        weak var value: RangeWithDefaultSwitchControlModuleInput?
    }

    private var recipeModuleInputs = [ControlType: WeakRecipeModuleInput]()
    /// The second Form control: it stands in the dock while the photo is being cropped
    private weak var cropFormModuleInput: ArraySwitchControlModuleInput?
    private weak var controlsListModuleInput: ControlsListModuleInput?

    // MARK: - Private variables

    private enum Constants {
        /// The strip always has them, the others come when they are changed
        static let mainSettings: [ControlType] = [.selectPreset, .exposureValue, .whiteBalance, .contrast,
                                                  .highlights, .shadows, .form]
        static let otherSettings: [ControlType] = [.whiteBalancePreset, .look, .gamma, .shoulder, .lift, .chrome,
                                                   .blackWhite, .red, .green, .blue, .noise, .grainSize, .bloom,
                                                   .bloomLevel, .halation, .frame, .borderColor]
        static let dockControls: [ControlType] = [.arrange, .shutter, .selectPreset]
        /// They change the shooting and not the photo. The file format is chosen when the photo is saved
        static let shootingControls: [ControlType] = [.device, .zoom, .focus, .exposure, .iso, .flash,
                                                      .format, .library, .ui]
        static let reducedCopyQuality: CGFloat = 0.95
        static let proportionsTolerance: CGFloat = 0.01
        static let openingText = "Opening the photo…"
    }

    /// nil until the original is on the device
    private var input: PhotoEditingInput?
    /// nil until the photo or its small copy is opened
    private var controls: PhotoEditControls?
    private var history: PhotoEditHistory?

    private var title = ""
    private var subtitle = ""
    private var loadingText = Constants.openingText

    /// The kind of the file, nil when it is not known
    private var format: String?

    /// A preset that needs PRO is shown in full while the wheel moves. It is
    /// never in the history, so there is no way to save it
    private var lockedPreset: (preset: CameraPreset, edit: PhotoAdjustment)?
    /// Selected as soon as PRO is unlocked
    private var presetToUnlock: CameraPreset?

    private var isSaving = false
    private var isComparing = false
    private var isCropping = false
    private var isAdjusting = false
    private var lastChangedType: ControlType?
    /// The controls are being set from the edit and must not change it
    private var isSyncing = false

    private var hasRequestedPlaceholder = false
    private var placeholder: UIImage?
    private var isReducedCopyOpened = false
    private var cancelLoading: (() -> Void)?

    deinit {
        cancelLoading?()
    }

}

// MARK: - PhotoEditorViewOutput
extension PhotoEditorPresenter: PhotoEditorViewOutput {

    func onViewDidLoad() {
        // The editor could have been closed in this mode
        arrangeService.isArrangeModeActivated = false

        updateProBadges()
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(updateProBadges),
                                               name: .proEntitlementDidChange,
                                               object: nil)

        setupCropControl()
        view.setupControls(with: moduleBuilder.buildSections(for: arrangeService.controlArrangement))
        view.setupDock(with: moduleBuilder.buildSections(for: Constants.dockControls))

        arrangeModuleInput?.setupSwitch(for: ArrangeCameraControl(action: { [weak self] in
            self?.changeArrangeMode()
        }))
        setupPresetControls()
        boardControlTypes.forEach({ moduleInput(for: $0)?.setEnabled(false) })
        reloadView()

        previewService.onFirstDraw = { [weak self] in
            self?.view.setPlaceholder(nil)
        }

        loadPhoto(fromOriginal: false) { [weak self] error in
            self?.closeAfterFailure(error)
        }
    }

    func onPhotoResize(to pixelSize: CGSize) {
        previewService.redraw()

        guard !hasRequestedPlaceholder else { return }

        hasRequestedPlaceholder = true
        inputService.requestImage(ofPhotoWith: photoIdentifier, pixelSize: pixelSize) { [weak self] image in
            // The edit is drawn over it as soon as the photo is open
            guard let self = self, self.history == nil else { return }

            self.placeholder = image
            self.view.setPlaceholder(image)
        }
    }

    func onSettingTap(_ type: ControlType) {
        guard type != .selectPreset else {
            view.expandPresetWheel()
            return
        }

        let arrangement = arrangeService.controlArrangement

        if let index = arrangement.firstIndex(of: type) {
            view.showControl(at: index)
            return
        }

        guard let emptyIndex = arrangement.firstIndex(of: .empty) else {
            // The same as in the camera: what to do with a full board is not decided yet
            Logger.shared.log("PhotoEditorPresenter: no empty slot for \(type.title)", type: .all)
            return
        }

        view.showControl(at: emptyIndex)
        presentControlsList(for: type, at: emptyIndex)
    }

    func onCompareChange(_ isComparing: Bool) {
        guard history != nil, isComparing != self.isComparing else { return }

        self.isComparing = isComparing
        reloadView()
        drawPhoto()
    }

    func onAdjustingChange(_ isAdjusting: Bool) {
        self.isAdjusting = isAdjusting

        guard !isAdjusting, history != nil else { return }

        commitEdit()
    }

    func onCropChange(translation: CGPoint, scale: CGFloat) {
        guard isCropping, let controls = controls, var edit = history?.current else { return }

        controls.moveCrop(of: &edit, by: translation, scale: scale)

        guard edit != history?.current else { return }

        history?.current = edit
        reloadView()
        drawPhoto()
    }

    func onCropChangeEnd() {
        commitEdit()
    }

    func onCropResetButtonTap() {
        guard let controls = controls, var edit = history?.current else { return }

        controls.resetCrop(of: &edit)
        history?.commit()
        history?.current = edit
        history?.commit()
        isCropping = false
        showEdit()
    }

    func onCropDoneButtonTap() {
        commitEdit()
        isCropping = false
        showEdit()
    }

    func didSelectPreset(at index: Int) {
        guard let controls = controls else { return }

        if lastChangedType != .selectPreset {
            history?.commit()
            lastChangedType = .selectPreset
        }

        // The wheel passes several presets in one turn, and each one is put on the same look
        guard let committed = history?.committed else { return }

        let preset = controls.presets[safe: index - 1]
        var edit = committed
        controls.apply(preset, to: &edit)
        lockedPreset = nil

        if let preset = preset, isLocked(edit, over: committed) {
            lockedPreset = (preset, edit)
            edit = committed
            controls.applyFreeValues(of: preset, to: &edit)
        }

        history?.current = edit
        showEdit()
    }

    func didEndPresetSelection() {
        history?.commit()

        guard let preset = lockedPreset?.preset else {
            reloadView()
            return
        }

        lockedPreset = nil
        showEdit()

        var film: PipelineLook?

        if case .string(let name)? = preset.values[PresetConstants.filmKey] {
            film = PipelineLook(rawValue: name)
        }

        presentPaywall(gate: .preset(film: film), presetToUnlock: preset)
    }

    func didTapControl(at index: Int) {
        onArrangeButtonTap(on: index)
    }

    func didMoveControl(from sourceIndex: Int, to destinationIndex: Int) {
        arrangeService.moveControl(from: sourceIndex, to: destinationIndex)
        reloadBoard()
    }

    func didDropControlToTrash(at index: Int) {
        guard let control = arrangeService.controlArrangement[safe: index], control != .empty else { return }

        arrangeService.update(control: .empty, at: index)
        reloadBoard()
    }

    func onOriginalButtonTap() {
        guard let input = input, let controls = controls, let edit = history?.current, !isSaving else { return }

        if input.isEditedElsewhere || input.isFromOriginal {
            presentBaseSheet(isFromOriginal: input.isFromOriginal)
        } else if let shotValues = edit.shotValues {
            presentShotSheet(shotValues: shotValues, controls: controls)
        } else {
            presentResetSheet(controls: controls)
        }
    }

    func onUndoButtonTap() {
        history?.undo()
        showEdit()
    }

    func onRedoButtonTap() {
        history?.redo()
        showEdit()
    }

    func onSaveButtonTap() {
        guard let input = input, !isSaving else { return }

        let copies = makeCopies(of: input)

        router.presentSaveSheet(with: makeSaveProps(for: input, copies: copies.map({ $0.props })), onCopy: { [weak self] index in
            self?.save(to: copies[index].destination)
        }, onLockedCopy: { [weak self] in
            self?.presentPaywall(gate: .control(.format))
        }, onReplace: { [weak self] in
            self?.save(to: .replacement)
        })
    }

    func onCloseButtonTap() {
        guard !isSaving else { return }

        guard hasChanges else {
            router.dismiss()
            return
        }

        router.presentDiscardSheet { [weak self] in
            self?.router.dismiss()
        }
    }

}

// MARK: - PhotoEditorRouterOutput
extension PhotoEditorPresenter: PhotoEditorRouterOutput {

}

// MARK: - MainCameraParentDisplayable
extension PhotoEditorPresenter: MainCameraParentDisplayable {

    func setRecipeModuleInput(_ moduleInput: RangeWithDefaultSwitchControlModuleInput?, for type: ControlType) {
        recipeModuleInputs[type] = WeakRecipeModuleInput(value: moduleInput)
    }

}

// MARK: - SwitchControlModuleOutput
extension PhotoEditorPresenter: SwitchControlModuleOutput {

    func didChangeSwitch(for control: CameraControl) {
        guard !isSyncing, let controls = controls, var edit = history?.current else { return }

        // VoiceOver turns the control itself and not the wheel over it
        if let control = control as? SelectPresetCameraControl {
            let index = control.selectedPresetName.flatMap({ name in
                controls.presets.firstIndex(where: { $0.name == name })
            })
            didSelectPreset(at: index.map({ $0 + 1 }) ?? 0)
            didEndPresetSelection()
            return
        }

        controls.apply(control, to: &edit)

        guard let current = history?.current, edit != current else { return }

        guard !isLocked(edit, over: current) else {
            syncControls([control.controlType])
            presentPaywall(gate: .control(control.controlType))
            return
        }

        // The previous dial may still be coming to rest: its turn is a step of its own
        if control.controlType != lastChangedType {
            history?.commit()
        }

        lastChangedType = control.controlType
        history?.current = edit

        if !isAdjusting {
            commitEdit()
        }

        // The two white balance controls set the same value, the last one wins
        switch control.controlType {
        case .whiteBalance:
            syncControls([.whiteBalancePreset])
        case .whiteBalancePreset:
            syncControls([.whiteBalance])
        default:
            break
        }

        reloadView()
        drawPhoto()
    }

    func onArrangeButtonTap(on index: Int) {
        guard let type = arrangeService.controlArrangement[safe: index] else { return }

        presentControlsList(for: type, at: index)
    }

}

// MARK: - ControlsListModuleOutput
extension PhotoEditorPresenter: ControlsListModuleOutput {

    func didUpdate(control: ControlType) {
        reloadBoard()
    }

}

// MARK: - PaywallModuleOutput
extension PhotoEditorPresenter: PaywallModuleOutput {

    func didUnlockPro() {
        guard let preset = presetToUnlock,
              let index = controls?.presets.firstIndex(where: { $0.id == preset.id }) else { return }

        presetToUnlock = nil
        didSelectPreset(at: index + 1)
        didEndPresetSelection()
    }

}

// MARK: - ManagePresetsModuleOutput
extension PhotoEditorPresenter: ManagePresetsModuleOutput {

    func didUpdatePresets() {
        syncControls([.selectPreset])
        reloadView()
    }

}

// MARK: - PRO
private extension PhotoEditorPresenter {

    @objc func updateProBadges() {
        moduleBuilder.isProBadgeHidden = proSubscriptionService.isProUnlocked
        reloadView()
    }

    func isLocked(_ edit: PhotoAdjustment, over previousEdit: PhotoAdjustment) -> Bool {
        return !proSubscriptionService.isProUnlocked && controls?.addsProValues(edit, to: previousEdit) == true
    }

    func presentPaywall(gate: PaywallGate, presetToUnlock: CameraPreset? = nil) {
        self.presetToUnlock = presetToUnlock
        router.presentPaywall(gate: gate, moduleOutput: self)
    }

}

// MARK: - Arrangement
private extension PhotoEditorPresenter {

    func changeArrangeMode() {
        arrangeService.isArrangeModeActivated.toggle()
        updateArrangeModeAppearance()
    }

    func updateArrangeModeAppearance() {
        let isActive = arrangeService.isArrangeModeActivated
        let control = ArrangeCameraControl(action: {})

        view.setArrangeMode(active: isActive)
        boardControlTypes.forEach({ moduleInput(for: $0)?.setArrangeModeActive(isActive) })
        emptyModuleInputMulticast.invoke({ $0?.setArrangeModeActive(isActive) })
        arrangeModuleInput?.updateTitle(isActive ? control.arrangementModeTitle : control.title)
    }

    func reloadBoard() {
        view.setupControls(with: moduleBuilder.buildSections(for: arrangeService.controlArrangement))
        setupPresetControls()
        syncControls(boardControlTypes)
        updateArrangeModeAppearance()
        reloadView()
    }

    func presentControlsList(for type: ControlType, at index: Int) {
        router.presentControlsList(moduleInput: &controlsListModuleInput,
                                   moduleOutput: self,
                                   arrangeService: arrangeService,
                                   excludedControls: Constants.shootingControls)
        controlsListModuleInput?.setup(with: type, at: index)
    }

}

// MARK: - Start of the edit
private extension PhotoEditorPresenter {

    func presentBaseSheet(isFromOriginal: Bool) {
        let props = PhotoEditorStartViewProps(
            title: "Start from",
            text: "This photo was edited in another app. Your dials work on top of the look you choose.",
            options: [PhotoEditorStartOptionViewProps(title: "Current Look",
                                                      text: "Keeps the edit made in Photos.",
                                                      isHighlighted: !isFromOriginal),
                      PhotoEditorStartOptionViewProps(title: "Original",
                                                      text: "Starts from the photo as it was shot.",
                                                      isHighlighted: isFromOriginal)])

        router.presentStartSheet(with: props) { [weak self] index in
            let shouldUseOriginal = index == 1

            if shouldUseOriginal != isFromOriginal {
                self?.changeBase(toOriginal: shouldUseOriginal)
            }
        }
    }

    func presentShotSheet(shotValues: [String: PresetValue], controls: PhotoEditControls) {
        let props = PhotoEditorStartViewProps(
            title: "Start from",
            text: "Control remembers how this photo was shot.",
            options: [PhotoEditorStartOptionViewProps(title: "As Shot",
                                                      text: "The preset and dials you had in the camera.",
                                                      isHighlighted: true),
                      PhotoEditorStartOptionViewProps(title: "Clean Original",
                                                      text: "All dials at zero, no preset.",
                                                      isHighlighted: false)])

        router.presentStartSheet(with: props) { [weak self] index in
            let isAsShot = index == 0
            var edit = controls.makeOpeningEdit(from: isAsShot ? PhotoAdjustment(values: shotValues) : nil)
            edit.shotValues = shotValues
            self?.startAgain(from: edit)
        }
    }

    func presentResetSheet(controls: PhotoEditControls) {
        let props = PhotoEditorStartViewProps(
            title: "Reset all edits?",
            text: "Every dial goes back to zero. You can undo this.",
            options: [PhotoEditorStartOptionViewProps(title: "Reset", text: nil, isHighlighted: true),
                      PhotoEditorStartOptionViewProps(title: "Cancel", text: nil, isHighlighted: false)])

        router.presentStartSheet(with: props) { [weak self] index in
            if index == 0 {
                self?.startAgain(from: controls.makeOpeningEdit(from: nil))
            }
        }
    }

    func startAgain(from edit: PhotoAdjustment) {
        history?.commit()
        history?.current = edit
        history?.commit()
        showEdit()
    }

    /// The dials stay as they are, only the photo under them changes
    func changeBase(toOriginal: Bool) {
        guard let previousInput = input, !isSaving else { return }

        let previousTitles = (title, subtitle)

        // There is nothing to save until the other photo is open
        input = nil
        loadingText = Constants.openingText
        reloadView()

        loadPhoto(fromOriginal: toOriginal) { [weak self] error in
            guard let self = self else { return }

            Logger.shared.log(error, descriptions: "PhotoEditorPresenter: cannot open another version of the photo")
            self.input = previousInput
            (self.title, self.subtitle) = previousTitles
            self.reloadView()
            AlertController.alert("Couldn't open the photo", message: "Check your connection and try again.")
        }
    }

}

// MARK: - Loading
private extension PhotoEditorPresenter {

    func loadPhoto(fromOriginal: Bool, onFailure: @escaping (Error) -> Void) {
        cancelLoading = inputService.loadInput(ofPhotoWith: photoIdentifier, fromOriginal: fromOriginal, progress: { [weak self] progress in
            guard let self = self, self.input == nil else { return }

            let percent = "\(Int(progress * 100.0))%"
            self.loadingText = "Downloading the original from iCloud… \(percent)"
            self.title = "iCloud"
            self.subtitle = "Downloading… \(percent)"
            self.reloadView()
            self.openReducedCopyIfPossible()
        }, completion: { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let input):
                self.open(input, onFailure: onFailure)
            case .failure(let error):
                onFailure(error)
            }
        })
    }

    func open(_ input: PhotoEditingInput, onFailure: @escaping (Error) -> Void) {
        previewService.open(input.data) { [weak self] result in
            guard let self = self else { return }

            do {
                let (photo, thumbnail) = try result.get()
                let adjustment = try input.adjustmentData.map({
                    try PhotoAdjustment(data: $0, presetMapper: self.presetMapper)
                })

                self.input = input
                self.setupTitles(for: input, photo: photo)
                self.show(photo, thumbnail: thumbnail, adjustment: adjustment)
            } catch {
                onFailure(error)
            }
        }
    }

    /// The edit made on the small copy fits the original as well. It can be saved when the original comes
    func openReducedCopyIfPossible() {
        guard !isReducedCopyOpened,
              inputService.canEditReducedCopy(ofPhotoWith: photoIdentifier),
              let data = placeholder?.jpegData(compressionQuality: Constants.reducedCopyQuality) else { return }

        isReducedCopyOpened = true
        previewService.open(data) { [weak self] result in
            guard let self = self, self.input == nil, let (photo, thumbnail) = try? result.get() else { return }

            self.show(photo, thumbnail: thumbnail, adjustment: nil)
        }
    }

    func show(_ photo: PreviewedPhoto, thumbnail: UIImage?, adjustment: PhotoAdjustment?) {
        let previousSize = self.controls?.photo.size
        let controls = PhotoEditControls(presetMapper: presetMapper, presetsStorage: presetsStorage, photo: photo)

        self.controls = controls
        view.setOriginalThumbnail(thumbnail)

        // The user is already editing the small copy or another version of the photo
        guard history == nil else {
            if let previousSize = previousSize, !hasSameProportions(previousSize, photo.size) {
                history?.updateAll({ controls.refitCrop(of: &$0) })
            }

            showEdit()
            return
        }

        history = PhotoEditHistory(opening: controls.makeOpeningEdit(from: adjustment))
        boardControlTypes.forEach({ moduleInput(for: $0)?.setEnabled(true) })
        showEdit()
    }

    /// The small copy is rounded to whole pixels, another version can be cropped
    func hasSameProportions(_ size: CGSize, _ otherSize: CGSize) -> Bool {
        return abs(size.width * otherSize.height / (size.height * otherSize.width) - 1.0) < Constants.proportionsTolerance
    }

    func closeAfterFailure(_ error: Error) {
        Logger.shared.log(error, descriptions: "PhotoEditorPresenter: cannot open the photo")
        router.dismiss()
        AlertController.alert("Couldn't open the photo", message: "Check your connection and try again.")
    }

    func setupTitles(for input: PhotoEditingInput, photo: PreviewedPhoto) {
        var details = PhotoDetails(size: photo.size, isRAW: photo.isRAW)

        if let source = CGImageSourceCreateWithData(input.data as CFData, nil),
           let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] {
            details.read(properties, type: CGImageSourceGetType(source) as String?)
        }

        format = details.format

        if photo.isRAW {
            title = "RAW"
        } else {
            title = input.isLivePhoto ? "Live Photo" : details.format ?? "Photo"
        }

        if input.isFromSharedAlbum {
            subtitle = "Shared album"
        } else if input.isShotWithControl {
            subtitle = "Shot with Control"
        } else if input.isFromOriginal {
            subtitle = "From the original"
        } else if input.isEditedElsewhere {
            subtitle = "Edited in Photos"
        } else if let cameraName = details.cameraName {
            subtitle = cameraName.hasPrefix("iPhone") ? "iPhone Camera" : cameraName
        } else {
            subtitle = "Imported"
        }
    }

}

// MARK: - Saving
private extension PhotoEditorPresenter {

    typealias PhotoCopy = (destination: PhotoSaveDestination, props: SavePhotoCopyViewProps)

    func makeCopies(of input: PhotoEditingInput) -> [PhotoCopy] {
        if controls?.photo.isRAW == true {
            let isLocked = !proSubscriptionService.isProUnlocked

            return [(.copy, SavePhotoCopyViewProps(format: "RAW",
                                                   buttonTitle: "Save RAW Copy",
                                                   text: "The RAW with your edit on top. You can come back to its full range later.",
                                                   isLocked: isLocked)),
                    (.convertedCopy(.heic), SavePhotoCopyViewProps(format: "HEIC",
                                                                   buttonTitle: "Save HEIC Copy",
                                                                   text: "A finished photo in a small file. The RAW stays next to it.",
                                                                   isLocked: isLocked)),
                    (.convertedCopy(.jpeg), SavePhotoCopyViewProps(format: "JPEG",
                                                                   buttonTitle: "Save JPEG Copy",
                                                                   text: "A finished photo that opens everywhere. The RAW stays next to it.",
                                                                   isLocked: false))]
        }

        // Photos shows the edit of any other file as a JPEG
        let name = format.flatMap({ ["HEIC", "JPEG"].contains($0) ? $0 : nil }) ?? "photo"
        let text = input.isLivePhoto
            ? "A still \(name) next to this one. The Live Photo keeps its motion."
            : "A new \(name) next to this one. This photo stays as it is."

        return [(.copy, SavePhotoCopyViewProps(format: name, buttonTitle: "Save as Copy", text: text, isLocked: false))]
    }

    func makeSaveProps(for input: PhotoEditingInput, copies: [SavePhotoCopyViewProps]) -> SavePhotoViewProps {
        let replaceText: String

        if input.isLivePhoto {
            replaceText = "Replacing would lose the motion. Save a copy instead."
        } else if input.isFromSharedAlbum {
            replaceText = "This photo is from a shared album, so it can't be changed. Save a copy instead."
        } else if !input.isEditable {
            replaceText = "This photo can't be changed. Save a copy instead."
        } else {
            replaceText = "The photo in your library changes. The original is kept, and you can revert to it any time."
        }

        return SavePhotoViewProps(copies: copies,
                                  replaceText: replaceText,
                                  isReplaceEnabled: input.isEditable && !input.isLivePhoto && !input.isFromSharedAlbum)
    }

    func save(to destination: PhotoSaveDestination) {
        guard let input = input, let controls = controls, let edit = history?.current, !isSaving else { return }

        setSaving(true)

        savingService.save(edit, settings: controls.makeSettings(for: edit), of: input, to: destination) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let identifier):
                self.trackEdit(edit, of: input, destination: destination)
                // The library is under the editor and already stands on the result when it is seen
                self.moduleOutput?.didSavePhoto(with: identifier, isCopy: destination != .replacement)
                self.router.dismiss()
            case .failure(let error):
                self.setSaving(false)

                // The user has changed their mind in the system alert
                guard (error as? CocoaError)?.code != .userCancelled else { return }

                Logger.shared.log(error, descriptions: "PhotoEditorPresenter: cannot save the photo")
                self.analyticsService.track(error: .editorSaveFailed)
                self.router.presentSaveFailureSheet { [weak self] in
                    self?.save(to: destination)
                }
            }
        }
    }

    func trackEdit(_ edit: PhotoAdjustment, of input: PhotoEditingInput, destination: PhotoSaveDestination) {
        guard let controls = controls, let opening = history?.opening else { return }

        let summary = EditSummary(isRAW: controls.photo.isRAW,
                                  isLivePhoto: input.isLivePhoto,
                                  isShotWithControl: input.isShotWithControl,
                                  destination: destination,
                                  preset: controls.selectedPreset(of: edit),
                                  controls: controls.controlsSetByUser(in: edit, since: opening))
        analyticsService.track(.editFinished, parameters: summary.parameters)
    }

    func setSaving(_ isSaving: Bool) {
        self.isSaving = isSaving
        reloadView()
    }

}

// MARK: - Showing the edit
private extension PhotoEditorPresenter {

    var boardControlTypes: [ControlType] {
        return arrangeService.controlArrangement + Constants.dockControls
    }

    /// What is on the screen
    var shownEdit: PhotoAdjustment? {
        return lockedPreset?.edit ?? history?.current
    }

    var hasChanges: Bool {
        return history?.isChanged == true || input?.isFromOriginal == true
    }

    /// A new form asks where to put the frame
    func commitEdit() {
        guard let controls = controls, let history = history else { return }

        if !controls.hasSameForm(history.committed, history.current), !isCropping {
            isCropping = true
            syncControls([.form])
            drawPhoto()
        }

        self.history?.commit()
        reloadView()
    }

    func showEdit() {
        syncControls(boardControlTypes)
        reloadView()
        drawPhoto()
    }

    func syncControls(_ types: [ControlType]) {
        guard let controls = controls, let edit = shownEdit else { return }

        isSyncing = true
        defer { isSyncing = false }

        for type in types {
            if let control = controls.makeControl(for: type, from: edit) {
                moduleInput(for: type)?.setupSwitch(for: control)
            }
        }

        if types.contains(.form), let control = controls.makeControl(for: .form, from: edit) {
            cropFormModuleInput?.setupSwitch(for: control)
        }
    }

    func drawPhoto() {
        guard let controls = controls, let edit = shownEdit else { return }

        if isComparing {
            previewService.draw(development: PhotoDevelopment(),
                                settings: controls.makeOriginalSettings(),
                                showsSurroundings: false)
            return
        }

        var settings = controls.makeSettings(for: edit)

        if isCropping {
            // The border would lie over the rest of the photo
            settings.frameRelativeWidth = 0.0
        }

        previewService.draw(development: edit.development ?? PhotoDevelopment(),
                            settings: settings,
                            showsSurroundings: isCropping)
    }

    func reloadView() {
        guard let controls = controls, let history = history, let edit = shownEdit else {
            view.setup(with: PhotoEditorViewProps(title: title,
                                                  subtitle: subtitle,
                                                  settings: [],
                                                  presetWheel: nil,
                                                  cropAspectRatio: nil,
                                                  isOriginalEnabled: false,
                                                  hint: PhotoEditorHintViewProps(text: loadingText, isHighlighted: false),
                                                  isComparing: false,
                                                  isUndoEnabled: false,
                                                  isRedoEnabled: false,
                                                  isSaveEnabled: false,
                                                  isSaving: false,
                                                  isCloseEnabled: true))
            return
        }

        let changedTypes = Set((Constants.mainSettings + Constants.otherSettings)
            .filter({ controls.isChanged($0, in: edit) }))

        boardControlTypes.forEach({ moduleInput(for: $0)?.setValueHighlighted(changedTypes.contains($0)) })
        cropFormModuleInput?.setValueHighlighted(changedTypes.contains(.form))

        let types = Constants.mainSettings + Constants.otherSettings.filter(changedTypes.contains)
        let settings: [ShootSettingViewProps] = types.compactMap { type in
            controls.makeControl(for: type, from: edit).flatMap { control in
                control.valueDescription.map {
                    ShootSettingViewProps(type: type,
                                          title: control.title,
                                          value: $0.value,
                                          isDefault: !changedTypes.contains(type),
                                          isHighlighted: changedTypes.contains(type))
                }
            }
        }

        view.setup(with: PhotoEditorViewProps(title: title,
                                              subtitle: subtitle,
                                              settings: settings,
                                              presetWheel: isSaving || isCropping ? nil : makePresetWheel(controls, edit),
                                              cropAspectRatio: isCropping ? controls.cropAspectRatio(of: edit) : nil,
                                              isOriginalEnabled: input != nil && !isSaving,
                                              hint: makeHint(isEdited: !changedTypes.isEmpty),
                                              isComparing: isComparing,
                                              isUndoEnabled: history.canUndo && !isSaving,
                                              isRedoEnabled: history.canRedo && !isSaving,
                                              isSaveEnabled: hasChanges && input != nil && !isSaving,
                                              isSaving: isSaving,
                                              isCloseEnabled: !isSaving))
    }

    func makeHint(isEdited: Bool) -> PhotoEditorHintViewProps {
        if isComparing {
            return PhotoEditorHintViewProps(text: "Original", isHighlighted: true)
        }

        if input == nil {
            return PhotoEditorHintViewProps(text: loadingText, isHighlighted: false)
        }

        return PhotoEditorHintViewProps(text: isEdited ? "Hold to see the original" : "Swipe for controls",
                                        isHighlighted: false)
    }

    func makePresetWheel(_ controls: PhotoEditControls, _ edit: PhotoAdjustment) -> PresetWheelViewProps {
        let presets = controls.presets
        let selectedIndex = controls.selectedPreset(of: edit).flatMap({ preset in
            presets.firstIndex(where: { $0.id == preset.id })
        })

        // Row 0 is "Off"
        let lockedIndexes = proSubscriptionService.isProUnlocked ? [] : Set(presets.indices
            .filter({ presets[$0].values.keys.contains(where: PresetConstants.isProKey) })
            .map({ $0 + 1 }))

        return PresetWheelViewProps(title: ControlType.selectPreset.title,
                                    names: [PresetConstants.virtualOffPresetName] + presets.map({ $0.name }),
                                    selectedIndex: selectedIndex.map({ $0 + 1 }) ?? 0,
                                    lockedIndexes: lockedIndexes)
    }

    func setupPresetControls() {
        savePresetModuleInput?.setupSwitch(for: SavePresetCameraControl(action: { [weak self] in
            self?.savePreset()
        }))
        managePresetsModuleInput?.setupSwitch(for: ManagePresetsCameraControl(action: { [weak self] in
            guard let self = self else { return }

            self.router.presentManagePresets(moduleOutput: self)
        }))
    }

    func savePreset() {
        guard let controls = controls, let edit = history?.current else { return }

        let values = controls.makePresetValues(from: edit)

        // The selected preset without any changes: nothing new to save
        guard controls.selectedPreset(of: edit)?.values != values else { return }

        history?.setPreset(presetsStorage.createPreset(values: values).id)
        didUpdatePresets()
    }

    /// Built before the board: the last built control is the one the builder reports
    func setupCropControl() {
        let sections = moduleBuilder.buildSections(for: [.form])

        guard let viewModel = sections.first?.items.first as? ControlContainerCellViewModel else { return }

        cropFormModuleInput = formModuleInput
        formModuleInput = nil
        view.setupCropControl(viewModel.embeddedView)
    }

    func moduleInput(for type: ControlType) -> SwitchControlModuleInput? {
        switch type {
        case .form:
            return formModuleInput
        case .whiteBalance:
            return whiteBalanceModuleInput
        case .whiteBalancePreset:
            return whiteBalancePresetModuleInput
        case .frame:
            return frameModuleInput
        case .borderColor:
            return borderColorModuleInput
        case .noise:
            return noiseModuleInput
        case .contrast:
            return contrastModuleInput
        case .red:
            return redModuleInput
        case .green:
            return greenModuleInput
        case .blue:
            return blueModuleInput
        case .blackWhite:
            return blackWhiteModuleInput
        case .savePreset:
            return savePresetModuleInput
        case .managePresets:
            return managePresetsModuleInput
        case .selectPreset:
            return selectPresetModuleInput
        case .arrange:
            return arrangeModuleInput
        default:
            return recipeModuleInputs[type]?.value
        }
    }

}
