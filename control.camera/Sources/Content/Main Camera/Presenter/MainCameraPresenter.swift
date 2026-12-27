//  VIPER Template created by Vladyslav Vdovychenko
//  
//  MainCameraPresenter.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import Foundation

class MainCameraPresenter: BasePresenter {
    
    // MARK: - Injected
    
    weak var view: MainCameraViewInputProtocol!
    var router: MainCameraRouterInputProtocol!
    
    weak var moduleOutput: MainCameraModuleOutput?
    weak var lightModuleInput: SimpleSwitchControlModuleInput?
    weak var formModuleInput: ArraySwitchControlModuleInput?
    weak var deviceModuleInput: ArraySwitchControlModuleInput?
    weak var zoomModuleInput: RangeSwitchControlModuleInput?
    weak var focusModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var exposureModuleInput: ArrayWithDefaultSwitchControlModuleInput?
    weak var isoModuleInput: ArrayWithDefaultSwitchControlModuleInput?
    weak var whiteBalanceModuleInput: RangeWithDefaultSwitchControlModuleInput?
    weak var whiteBalancePresetModuleInput: ArrayWithDefaultSwitchControlModuleInput?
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
    
    var emptyModuleInputMulticast: MulticastDelegate<SwitchControlModuleInput?> = MulticastDelegate<SwitchControlModuleInput?>()

    /// The control modules are owned by their cells, as with the weak
    /// properties above
    private struct WeakRecipeModuleInput {
        weak var value: RangeWithDefaultSwitchControlModuleInput?
    }

    private var recipeModuleInputs = [ControlType: WeakRecipeModuleInput]()
    
    weak var uiModuleInput: SimpleSwitchControlModuleInput?
    weak var libraryModuleInput: ActionSwitchControlModuleInput?
    weak var shutterButtonInput: ShutterButtonCellInput?
    
    weak var controlsListModuleInput: ControlsListModuleInput?
    
    var moduleBuilder: MainCameraModulesBuilder!
    var camera: CameraConfiguration!
    var liveApplier: CameraLiveApplier!
    var settingsStorage: CameraSettingsStorage!
    var arrangeService: ControlArrangeService!
    var soundService: ShutterSoundService!
    var captureEventService: CaptureEventListeningService!
    var presetsStorage: PresetsStorage!
    var presetMapper: PresetMapper!
    var proSubscriptionService: ProSubscriptionService!
    var onboardingService: OnboardingService!
    var lastPhotoService: LastPhotoService!
    var analyticsService: AnalyticsService!
    var feedbackService: FeedbackService!

    /// The photos of the current visit, sent as one event
    var shootSummary = ShootSummary()
    var captureTrigger = ShootSummary.Trigger.screen

    /// A visit lasts until the app goes to the background
    var visitStartDate = Date()
    var lastPaywallDate: Date?
    /// The question that is about to appear
    var feedbackWorkItem: DispatchWorkItem?

    /// What the user did with the frame of the Shoot page
    enum FrameFocusState {
        case none
        case point
        case locked
    }

    var frameFocusState = FrameFocusState.none

    /// Texts of what the camera currently chooses for the controls left in auto
    var liveValueTitles = [ControlType: String]()

    /// setupSwitch fires didChangeSwitch synchronously, so programmatic
    /// rebuilds of the select preset control must not re-apply presets
    private var isRebuildingSelectPresetControl = false
    /// The preset wheel applies presets while it moves, and the paywall
    /// has to wait until it stops
    private var isSelectingWithPresetWheel = false

    /// updateSwitch fires didChangeSwitch synchronously, so mirroring one
    /// white balance control into the other must not re-apply it
    private var isSyncingWhiteBalanceControls = false
    
    lazy var shutterButtonAction: (() -> Void) = {
        self.captureTrigger = .screen
        self.camera.capturePhoto()
    }
    
    private var allSwitchModuleInputs: [SwitchControlModuleInput?] {
        return [
            lightModuleInput,
            formModuleInput,
            deviceModuleInput,
            zoomModuleInput,
            focusModuleInput,
            exposureModuleInput,
            isoModuleInput,
            whiteBalanceModuleInput,
            whiteBalancePresetModuleInput,
            arrangeModuleInput,
            uiModuleInput,
            libraryModuleInput,
            formatModuleInput,
            frameModuleInput,
            borderColorModuleInput,
            noiseModuleInput,
            contrastModuleInput,
            redModuleInput,
            greenModuleInput,
            blueModuleInput,
            blackWhiteModuleInput,
            savePresetModuleInput,
            selectPresetModuleInput,
            managePresetsModuleInput
        ] + recipeModuleInputs.values.map({ $0.value as SwitchControlModuleInput? })
    }
    
}

// MARK: - MainCameraParentDisplayable
extension MainCameraPresenter: MainCameraParentDisplayable {

    func setRecipeModuleInput(_ moduleInput: RangeWithDefaultSwitchControlModuleInput?, for type: ControlType) {
        recipeModuleInputs[type] = WeakRecipeModuleInput(value: moduleInput)
    }

}

// MARK: - Module Input
extension MainCameraPresenter: MainCameraModuleInput {
    
}

// MARK: - View - Presenter
extension MainCameraPresenter: MainCameraViewOutputProtocol {
    
    func onViewDidLoad() {
        camera.configure()
        camera.settings.logSettings()
        soundService.prepare()
        lastPhotoService.start()

        updateProState()
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(didChangeProEntitlement),
                                               name: .proEntitlementDidChange,
                                               object: nil)
    }

    @objc private func didChangeProEntitlement() {
        updateProState()
        reloadShootSettings()

        if !proSubscriptionService.isProUnlocked {
            resetLockedProValues()
            presentTrialEndPaywallIfNeeded()
        }
    }

    private func updateProState() {
        moduleBuilder.isProBadgeHidden = proSubscriptionService.isProUnlocked

        // A purchase during the trial cancels the paywall of its end
        if proSubscriptionService.isProUnlocked {
            onboardingService.isTrialEndPaywallPending = proSubscriptionService.isOnTrial
        }
    }
    
    func didSetupCameraLayer() {
        camera.startSession()
        setupControls()
    }
    
    func onViewWillAppear() {
        
    }
    
    func onViewWillDisappear() {
        
    }
    
    func onViewDidAppear() {
        captureEventService.start()
        presentTrialEndPaywallIfNeeded()
    }

    func didTapControl(at index: Int) {
        onArrangeButtonTap(on: index)
    }

    func didMoveControl(from sourceIndex: Int, to destinationIndex: Int) {
        arrangeService.moveControl(from: sourceIndex, to: destinationIndex)
        reloadArrangedControls()
    }

    func didDropControlToTrash(at index: Int) {
        guard let control = arrangeService.controlArrangement[safe: index], control != .empty else {
            return
        }

        arrangeService.update(control: .empty, at: index)
        reloadArrangedControls()
    }

    func didSelectPreset(at index: Int) {
        let names = (presetsStorage.builtInPresets + presetsStorage.presets).map({ $0.name })
        // Row 0 is the virtual "Off" preset. The control module applies the
        // selection the same way as its own picker does
        let control = SelectPresetCameraControl(presetNames: names, selected: names[safe: index - 1])
        isSelectingWithPresetWheel = true
        selectPresetModuleInput?.setupSwitch(for: control)
        isSelectingWithPresetWheel = false

        liveApplier.previewEffects(of: lockedPresetPreviewStorage())
    }

    func didEndPresetSelection() {
        liveApplier.previewEffects(of: nil)
        presentPresetPaywallIfNeeded()
    }

    func didTapShootSetting(_ type: ControlType) {
        openControl(of: type)
    }

    func didTapTrial() {
        lastPaywallDate = Date()
        // Without the output: the PRO values are applied already, and a purchase
        // must not replace what the user has changed after choosing a preset
        router.presentFullPaywall(moduleOutput: nil)
    }

    func didTapFrame(at point: CGPoint) {
        // A tap on a locked frame only unlocks it
        if frameFocusState == .locked {
            resetFrameFocus()
            camera.resetFocusPoint()
            return
        }

        focusFrame(at: point, isLocked: false)
    }

    func didHoldFrame(at point: CGPoint) {
        focusFrame(at: point, isLocked: true)
    }

    func didTapLastPhoto() {
        openLibrary()
    }

    func onViewDidDisappear() {
        captureEventService.stop()
    }

    func onApplicationDidEnterBackground() {
        trackShootSummary()
        cancelFeedback()
        visitStartDate = Date()
    }
    
}

// MARK: - Router - Presenter
extension MainCameraPresenter: MainCameraRouterOutputProtocol {
    
}

// MARK: - Camera - Presenter
extension MainCameraPresenter: CameraConfigurationOutput {
    
    func didLoseFocusPoint() {
        resetFrameFocus()
    }

    func didChangeLiveValues(_ values: CameraLiveValues) {
        updateLiveValueTitles(with: values)
    }

    func didChangeInputDevice() {
        resetFrameFocus()
        resetZoomControl()
        resetFocusControl()
        resetISOControl()
        resetExposureControl()
        resetWhiteBalanceControl()
    }
    
    func didChangePhotoFormat() {        
        // zoom
        let isZoomControlEnabled = camera.settings.isLockedFocusSupported && !isInRAWFormat
        
        if isInRAWFormat {
            let maxZoom = min(10.0, camera.settings.maxZoom)
            let controlValue = ZoomCameraControl(min: camera.settings.minZoom,
                                                 max: maxZoom,
                                                 step: 0.1,
                                                 selected: camera.settings.minZoom)
            zoomModuleInput?.updateSwitch(for: controlValue)
        }
        zoomModuleInput?.setEnabled(isZoomControlEnabled)
        
        // form
        let isFormControlEnabled = !isRAWSavedUntouched
        
        if isRAWSavedUntouched {
            let controlValue = FormCameraControl()
            formModuleInput?.updateSwitch(for: controlValue)
        }
        formModuleInput?.setEnabled(isFormControlEnabled)
        
        // border
        let isBorderControlEnabled = !isRAWSavedUntouched
        
        if isRAWSavedUntouched {
            let controlValue = FrameCameraControl(selected: 0)
            frameModuleInput?.updateSwitch(for: controlValue)
        }
        frameModuleInput?.setEnabled(isBorderControlEnabled)
        
        // noise
        let isNoiseControlEnabled = !isRAWSavedUntouched
        if isRAWSavedUntouched {
            let controlValue = NoiseCameraControl(selected: 0)
            noiseModuleInput?.updateSwitch(for: controlValue)
        }
        noiseModuleInput?.setEnabled(isNoiseControlEnabled)
    }
    
    func didSetAutoISO() {
        resetExposureControl()
    }
    
    func didSetAutoExposure() {
        resetISOControl()
    }
    
    func willCapture() {
        cancelFeedback()
        view.setCaptureAnimation(active: true)
        soundService.play()
        shutterButtonInput?.setShutterButton(enabled: false)
    }
    
    func didCapture() {
        view.setCaptureAnimation(active: false)
        shutterButtonInput?.setShutterButton(enabled: true)
        addPhotoToShootSummary()
        feedbackService.didTakePhoto()

        presentFirstPhotoPaywallIfNeeded()
    }

    /// The full paywall is offered once, right after the first photo:
    /// by then the user has seen what the camera does
    private func presentFirstPhotoPaywallIfNeeded() {
        guard !onboardingService.isFirstPhotoPaywallShown,
              !proSubscriptionService.isProUnlocked else {
            return
        }

        onboardingService.isFirstPhotoPaywallShown = true

        // Lets the capture animation finish first
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self else { return }

            self.lastPaywallDate = Date()
            self.router.presentFullPaywall(moduleOutput: self)
        }
    }

    /// Once, when the user comes back after the last day of the trial.
    /// While another screen is open, it waits for the camera
    private func presentTrialEndPaywallIfNeeded() {
        guard onboardingService.isTrialEndPaywallPending,
              proSubscriptionService.trialState == .ended,
              !proSubscriptionService.isProUnlocked,
              router.canPresentPaywall else {
            return
        }

        onboardingService.isTrialEndPaywallPending = false
        lastPaywallDate = Date()
        router.presentFullPaywall(moduleOutput: self)
    }
    
}

// MARK: - SwitchControlModuleOutput
extension MainCameraPresenter: SwitchControlModuleOutput {
    
    func didChangeSwitch(for control: CameraControl) {
        // PRO controls only accept non-neutral values with the subscription:
        // the attempt is reverted and the paywall is shown instead
        if control.controlType.isProControl,
           !proSubscriptionService.isProUnlocked,
           hasActiveProValue(control) {
            revertProControl(control)
            lastPaywallDate = Date()
            router.presentPaywall(gate: .control(control.controlType), moduleOutput: self)
            return
        }

        // "Custom" is only shown as a mirror of WB Temp: when the user
        // returns to it with a double tap, it means auto white balance
        if let presetControl = control as? WhiteBalancePresetCameraControl,
           presetControl.isCustom,
           !isSyncingWhiteBalanceControls {
            whiteBalancePresetModuleInput?.updateSwitch(for: WhiteBalancePresetCameraControl())
            return
        }

        #if !targetEnvironment(simulator)
        settingsStorage.store(control)

        if !isSyncingWhiteBalanceControls {
            liveApplier.applyControlIfNeeded(control)
        }
        #endif

        syncWhiteBalanceControls(with: control)

        // The border color only makes sense while the border itself is on
        if let frameControl = control as? FrameCameraControl {
            borderColorModuleInput?.setEnabled(frameControl.isActive)
        }

        if let selectPresetControl = control as? SelectPresetCameraControl {
            handlePresetSelection(named: selectPresetControl.selectedPresetName)
        }

        // The lens position set by hand replaces the tapped point
        if let focusControl = control as? FocusCameraControl, case .locked = focusControl.focusType {
            resetFrameFocus()
        }

        reloadShootSettings()
    }
    
    func onArrangeButtonTap(on index: Int) {
        guard let selectedControlType = arrangeService.controlArrangement[safe: index] else {
            return
        }
        
        router.presentControlsList(moduleInput: &controlsListModuleInput,
                                   moduleOutput: self)
        controlsListModuleInput?.setup(with: selectedControlType, at: index)
    }
    
}

private extension MainCameraPresenter {
    
    var isInRAWFormat: Bool {
        settingsStorage.formatControl.photoFormat.isRAW
    }

    /// The old saving path keeps RAW untouched, so the form, the border
    /// and the noise are locked there. The new pipeline develops RAW
    /// with every effect
    var isRAWSavedUntouched: Bool {
        return isInRAWFormat && !FeatureFlags.isNewPipelineEnabled
    }
    
    // MARK: - Main controls function
    func setupControls() {
        let sections = moduleBuilder.buildSections(for: arrangeService.controlArrangement)
        view.setup(with: sections)

        let dockSections = moduleBuilder.buildSections(for: ControlType.dockControls)
        view.setupDock(with: dockSections)
        
        setupLightControl()
        setupFormControl()
        setupDeviceControl()
        setupZoomControl()
        setupFocusControl()
        setupExposureControl()
        setupISOControl()
        setupWhiteBalanceControl()
        setupUIControl()
        setupFormatControl()
        setupFrameControl()
        setupBorderColorControl()
        setupNoiseControl()
        setupColorCorrectionControls()
        setupRecipeControls()
        setupBlackWhiteControl()
        setupSavePresetControl()
        setupSelectPresetControl()
        setupManagePresetsControl()
        setupLibraryControl()
        setupArrangeControl()

        // The selection is persisted, but the effect controls start with the
        // base values, so the last selected preset is re-applied explicitly
        applySelectedPresetIfNeeded()

        applyLiveValueTitles()
        reloadShootSettings()
    }

    func applySelectedPresetIfNeeded() {
        guard let preset = presetsStorage.selectedPreset else {
            return
        }

        apply(values: preset.values)
    }
    
    // MARK: - Light control
    func setupLightControl() {
        guard camera.settings.isFlashAvailable else {
            return
        }
        
        let controlValue = FlashCameraControl()
        lightModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    // MARK: - Form control
    func setupFormControl() {
        let controlValue = FormCameraControl()
        
        formModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    func resetFormControl() {
        let isControlEnabled = !isInRAWFormat
        let controlValue = FormCameraControl()
        
        formModuleInput?.updateSwitch(for: controlValue)
        formModuleInput?.setEnabled(isControlEnabled)
    }
    
    // MARK: - Device control
    func setupDeviceControl() {
        let availableDevices = camera.availableDevices
        let controlValue = VideoDeviceCameraControl(for: availableDevices)
        deviceModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    // MARK: - Zoom control
    func setupZoomControl() {
        let maxZoom = min(10.0, camera.settings.maxZoom)
        
        let controlValue = ZoomCameraControl(min: camera.settings.minZoom,
                                             max: maxZoom,
                                             step: 0.1,
                                             selected: camera.settings.minZoom)
        zoomModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    func resetZoomControl() {
        let isControlEnabled = camera.settings.isLockedFocusSupported && !isInRAWFormat
        let maxZoom = min(10.0, camera.settings.maxZoom)
        
        let controlValue = ZoomCameraControl(min: camera.settings.minZoom,
                                             max: maxZoom,
                                             step: 0.1,
                                             selected: camera.settings.minZoom)
        
        zoomModuleInput?.updateSwitch(for: controlValue)
        zoomModuleInput?.setEnabled(isControlEnabled)
    }
    
    // MARK: - Focus
    func setupFocusControl() {
        guard camera.settings.isLockedFocusSupported else {
            return
        }
        
        let controlValue = FocusCameraControl(min: camera.settings.minLensPosition,
                                              max: camera.settings.maxLensPosition,
                                              focus: .auto)
        
        focusModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    func resetFocusControl() {
        guard camera.settings.isLockedFocusSupported else {
            focusModuleInput?.setEnabled(false)
            return
        }
        
        let controlValue = FocusCameraControl(min: camera.settings.minLensPosition,
                                              max: camera.settings.maxLensPosition,
                                              focus: .auto)
        
        focusModuleInput?.setEnabled(true)
        focusModuleInput?.updateSwitch(for: controlValue)
    }
    
    // MARK: - Exposure
    func setupExposureControl() {
        guard camera.settings.isCustomExposureSupported else {
            return
        }
        
        let controlValue = ExposureCameraControl(min: camera.settings.minExposure,
                                                 max: camera.settings.maxExposure,
                                                 exposure: .auto)
        
        exposureModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    func resetExposureControl() {
        guard camera.settings.isCustomExposureSupported else {
            exposureModuleInput?.setEnabled(false)
            return
        }
        
        let controlValue = ExposureCameraControl(min: camera.settings.minExposure,
                                                 max: camera.settings.maxExposure,
                                                 exposure: .auto)
        
        exposureModuleInput?.setEnabled(true)
        exposureModuleInput?.updateSwitch(for: controlValue)
    }
    
    // MARK: - ISO
    func setupISOControl() {
        guard camera.settings.isCustomExposureSupported else {
            return
        }
        
        let controlValue = ISOCameraControl(min: camera.settings.minISO,
                                            max: camera.settings.maxISO,
                                            iso: .auto)
        
        isoModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    func resetISOControl() {
        guard camera.settings.isCustomExposureSupported else {
            isoModuleInput?.setEnabled(false)
            return
        }
        
        let controlValue = ISOCameraControl(min: camera.settings.minISO,
                                            max: camera.settings.maxISO,
                                            iso: .auto)
        isoModuleInput?.setEnabled(true)
        isoModuleInput?.updateSwitch(for: controlValue)
    }
    
    // MARK: - White balance
    func setupWhiteBalanceControl() {
        guard camera.settings.isLockedWhiteBalanceSupported else {
            return
        }
        
        let controlValue = WhiteBalanceCameraControl(type: .auto)
        
        whiteBalanceModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
        
        let presetControlValue = WhiteBalancePresetCameraControl()
        
        whiteBalancePresetModuleInput?.setupSwitch(for: presetControlValue)
        settingsStorage.store(presetControlValue)
    }
    
    /// WB Temp and White Balance show one camera state: the control the
    /// user has just changed wins, the other one mirrors it
    func syncWhiteBalanceControls(with control: CameraControl) {
        guard !isSyncingWhiteBalanceControls else {
            return
        }

        isSyncingWhiteBalanceControls = true
        defer { isSyncingWhiteBalanceControls = false }

        switch control {
        case let temperatureControl as WhiteBalanceCameraControl:
            var isCustom = false

            if case .locked = temperatureControl.whiteBalanceType {
                isCustom = true
            }

            // WB Temp fires on every drum tick, "Custom" is set only once
            if isCustom, settingsStorage.whiteBalancePresetControl?.isCustom == true {
                return
            }

            let mirror = WhiteBalancePresetCameraControl(isCustom: isCustom)
            settingsStorage.store(mirror)
            whiteBalancePresetModuleInput?.updateSwitch(for: mirror)

        case let presetControl as WhiteBalancePresetCameraControl:
            let type: WhiteBalanceType = presetControl.preset.map { .locked(kelvinTemp: $0.temperature) } ?? .auto
            let mirror = WhiteBalanceCameraControl(type: type)
            settingsStorage.store(mirror)
            whiteBalanceModuleInput?.updateSwitch(for: mirror)

        default:
            break
        }
    }
    
    func resetWhiteBalanceControl() {
        guard camera.settings.isLockedWhiteBalanceSupported else {
            whiteBalanceModuleInput?.setEnabled(false)
            whiteBalancePresetModuleInput?.setEnabled(false)
            return
        }
        
        let controlValue = WhiteBalanceCameraControl(type: .auto)
        
        whiteBalanceModuleInput?.setEnabled(true)
        whiteBalanceModuleInput?.updateSwitch(for: controlValue)
        whiteBalancePresetModuleInput?.setEnabled(true)
        whiteBalancePresetModuleInput?.updateSwitch(for: WhiteBalancePresetCameraControl())
    }
    
    // MARK: - UI control
    func setupUIControl() {
        let controlValue = ShowUICameraControl()
        
        uiModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    // MARK: - Library control
    func setupLibraryControl() {
        let action: (() -> Void) = { [weak self] in
            self?.openLibrary()
        }
        
        let controlValue = LibraryCameraControl(action: action)
        
        libraryModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    // MARK: - Format control
    func setupFormatControl() {
        let controlValue = FormatCameraControl()
        
        formatModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    // MARK: - Frame control
    func setupFrameControl() {
        let controlValue = FrameCameraControl(selected: 0)

        frameModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }

    // MARK: - Border color control
    func setupBorderColorControl() {
        let controlValue = BorderColorCameraControl()

        borderColorModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)

        borderColorModuleInput?.setEnabled(settingsStorage.frameControl?.isActive ?? false)
    }

    // MARK: - Noise control
    func setupNoiseControl() {
        let controlValue = NoiseCameraControl(selected: 0)

        noiseModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }

    // MARK: - Color correction controls
    func setupColorCorrectionControls() {
        let channelInputs: [(ColorCorrectionCameraControl.Channel, RangeWithDefaultSwitchControlModuleInput?)] = [
            (.contrast, contrastModuleInput),
            (.red, redModuleInput),
            (.green, greenModuleInput),
            (.blue, blueModuleInput)
        ]

        for (channel, moduleInput) in channelInputs {
            let controlValue = ColorCorrectionCameraControl(channel: channel, selected: 0)

            moduleInput?.setupSwitch(for: controlValue)
            settingsStorage.store(controlValue)
        }
    }

    // MARK: - Recipe controls
    func setupRecipeControls() {
        for type in ControlType.recipeControlTypes {
            guard let controlValue = RecipeCameraControl(type: type) else {
                continue
            }

            recipeModuleInputs[type]?.value?.setupSwitch(for: controlValue)
            settingsStorage.store(controlValue)
        }
    }

    // MARK: - Black and white control
    func setupBlackWhiteControl() {
        let controlValue = BlackWhiteCameraControl()

        blackWhiteModuleInput?.setupSwitch(for: controlValue)
         settingsStorage.store(controlValue)
    }

    // MARK: - PRO gating

    func hasActiveProValue(_ control: CameraControl) -> Bool {
        switch control {
        case let noiseControl as NoiseCameraControl:
            return noiseControl.isActive
        case let colorCorrectionControl as ColorCorrectionCameraControl:
            return !colorCorrectionControl.isNeutral
        case let recipeControl as RecipeCameraControl:
            return !recipeControl.isNeutral
        case let formatControl as FormatCameraControl:
            return formatControl.photoFormat != .jpeg
        default:
            return false
        }
    }

    func revertProControl(_ control: CameraControl) {
        // The format is not a part of a preset, so the mapper does not make it
        let baseControl = control is FormatCameraControl
            ? FormatCameraControl()
            : presetMapper.makeControl(for: control.controlType, from: nil)

        guard let baseControl = baseControl else {
            return
        }

        settingsStorage.store(baseControl)
        updateModuleInput(for: control.controlType, with: baseControl)
    }

    /// PRO has ended while the camera is open: what it had turned on must
    /// not stay in the preview and in the next photos
    func resetLockedProValues() {
        // The controls are not set up yet, and they start with the base values
        guard settingsStorage.formatControl != nil else { return }

        let controls: [CameraControl?] = [settingsStorage.formatControl,
                                          settingsStorage.noiseControl,
                                          settingsStorage.redControl,
                                          settingsStorage.greenControl,
                                          settingsStorage.blueControl]

        (controls.compactMap({ $0 }) + Array(settingsStorage.recipeControls.values))
            .filter({ $0.controlType.isProControl && hasActiveProValue($0) })
            .forEach(revertProControl)

        if let preset = presetsStorage.selectedPreset, containsLockedProValues(preset.values) {
            apply(values: preset.values)
        }

        reloadShootSettings()
    }

    // MARK: - Preset controls

    func setupSavePresetControl() {
        let action: (() -> Void) = { [weak self] in
            self?.saveCurrentPreset()
        }

        let controlValue = SavePresetCameraControl(action: action)
        savePresetModuleInput?.setupSwitch(for: controlValue)
    }

    func setupSelectPresetControl() {
        let names = (presetsStorage.builtInPresets + presetsStorage.presets).map({ $0.name })
        let controlValue = SelectPresetCameraControl(presetNames: names,
                                                     selected: presetsStorage.selectedPreset?.name)

        isRebuildingSelectPresetControl = true
        selectPresetModuleInput?.setupSwitch(for: controlValue)
        isRebuildingSelectPresetControl = false

        let presetNames = controlValue.controlValue.array
        let selectedIndex = controlValue.controlValue.selected.flatMap({ presetNames.firstIndex(of: $0) })
        let props = PresetWheelViewProps(title: controlValue.title,
                                         names: presetNames.map(controlValue.controlType.title(ofValue:)),
                                         selectedIndex: selectedIndex ?? 0)
        view.setupPresetWheel(with: props)
    }

    func setupManagePresetsControl() {
        let action: (() -> Void) = { [weak self] in
            self?.openManagePresets()
        }

        let controlValue = ManagePresetsCameraControl(action: action)
        managePresetsModuleInput?.setupSwitch(for: controlValue)
    }

    func openManagePresets() {
        router.presentManagePresets(moduleOutput: self)
    }

    func saveCurrentPreset() {
        let values = presetMapper.snapshot(from: settingsStorage)

        // The selected preset without any changes: nothing new to save
        if let selectedPreset = presetsStorage.selectedPreset, selectedPreset.values == values {
            return
        }

        let preset = presetsStorage.createPreset(values: values)
        presetsStorage.selectedPresetId = preset.id

        setupSelectPresetControl()
    }

    func handlePresetSelection(named name: String?) {
        guard !isRebuildingSelectPresetControl else {
            return
        }

        guard let name = name else {
            presetsStorage.selectedPresetId = nil
            apply(values: [:])
            return
        }

        guard let preset = presetsStorage.preset(named: name),
              preset.id != presetsStorage.selectedPresetId else {
            return
        }

        presetsStorage.selectedPresetId = preset.id
        apply(values: preset.values)

        if !isSelectingWithPresetWheel {
            presentPresetPaywallIfNeeded()
        }
    }

    /// The preset is applied without its PRO values, and the paywall
    /// explains why. After the unlock it is re-applied in full
    func presentPresetPaywallIfNeeded() {
        guard let preset = presetsStorage.selectedPreset,
              containsLockedProValues(preset.values) else {
            return
        }

        lastPaywallDate = Date()
        router.presentPaywall(gate: .preset(film: film(in: preset.values)), moduleOutput: self)
    }

    /// The selected preset in full, with the PRO values that are not applied
    /// without the subscription: the moving wheel shows them in the live
    /// preview. The settings storage must not get them, photos read from it
    func lockedPresetPreviewStorage() -> CameraSettingsStorage? {
        guard let values = presetsStorage.selectedPreset?.values, containsLockedProValues(values) else {
            return nil
        }

        let storage = CameraSettingsStorageImplementation()
        storage.film = film(in: values)

        // The format is not a part of a preset, and the white balance
        // is never locked: the camera already shows it
        let currentControls: [CameraControl?] = [settingsStorage.formatControl,
                                                 settingsStorage.whiteBalanceControl,
                                                 settingsStorage.whiteBalancePresetControl]
        currentControls.compactMap({ $0 }).forEach(storage.store)

        for type in presetMapper.presetableControlTypes where type != .whiteBalance && type != .whiteBalancePreset {
            presetMapper.makeControl(for: type, from: values[type.rawValue]).map(storage.store)
        }

        return storage
    }

    func film(in values: [String: PresetValue]) -> PipelineLook? {
        guard case .string(let name)? = values[PresetConstants.filmKey] else {
            return nil
        }

        return PipelineLook(rawValue: name)
    }

    /// Restores every preset-able control: values from the preset,
    /// everything else back to the base settings
    func apply(values: [String: PresetValue]) {
        // A film preset is PRO as a whole: its grain and glow without the
        // film colors would be a different look, so nothing of it is applied
        let isFilmLocked = values[PresetConstants.filmKey] != nil && !proSubscriptionService.isProUnlocked
        let values = isFilmLocked ? [:] : values

        settingsStorage.film = film(in: values)

        let namesWhiteBalancePreset = values[ControlType.whiteBalancePreset.rawValue] != nil

        for type in presetMapper.presetableControlTypes {
            // WB Temp and White Balance show one camera state: only the one
            // the preset names is applied, and the other mirrors it. Applying
            // both would let the second one switch the camera back to auto
            if type == .whiteBalance || type == .whiteBalancePreset {
                let isNamedByPreset = (type == .whiteBalancePreset) == namesWhiteBalancePreset

                guard isNamedByPreset, camera.settings.isLockedWhiteBalanceSupported else {
                    continue
                }
            }

            // RAW locks the aspect ratio to 3:4, so the form value stays intact
            if type == .form && isRAWSavedUntouched {
                continue
            }

            // PRO values from presets are not applied without the
            // subscription: the control falls back to the base value.
            // Gating here is essential, because the values go straight
            // into the settings storage that the live preview and the
            // saving pipeline read from
            let isLocked = type.isProControl && !proSubscriptionService.isProUnlocked
            let value = isLocked ? nil : values[type.rawValue]

            guard let control = presetMapper.makeControl(for: type, from: value) else {
                continue
            }

            settingsStorage.store(control)
            updateModuleInput(for: type, with: control)
        }

        // Controls that are not on the grid have no module to report the change
        reloadShootSettings()
    }

    func containsLockedProValues(_ values: [String: PresetValue]) -> Bool {
        guard !proSubscriptionService.isProUnlocked else {
            return false
        }

        return values.keys.contains(where: PresetConstants.isProKey)
    }

    func updateModuleInput(for type: ControlType, with control: CameraControl) {
        switch type {
        case .whiteBalance:
            updateWhiteBalance(whiteBalanceModuleInput, with: control)
        case .whiteBalancePreset:
            updateWhiteBalance(whiteBalancePresetModuleInput, with: control)
        case .format:
            formatModuleInput?.updateSwitch(for: control)
        case .frame:
            frameModuleInput?.updateSwitch(for: control)
        case .borderColor:
            borderColorModuleInput?.updateSwitch(for: control)
        case .noise:
            noiseModuleInput?.updateSwitch(for: control)
        case .contrast:
            contrastModuleInput?.updateSwitch(for: control)
        case .red:
            redModuleInput?.updateSwitch(for: control)
        case .green:
            greenModuleInput?.updateSwitch(for: control)
        case .blue:
            blueModuleInput?.updateSwitch(for: control)
        case .blackWhite:
            blackWhiteModuleInput?.updateSwitch(for: control)
        default:
            recipeModuleInputs[type]?.value?.updateSwitch(for: control)
        }
    }

    /// A control module passes its new value on to the camera. A white
    /// balance control that is not on the grid has no module, so the
    /// camera and the mirror control get the value directly
    func updateWhiteBalance(_ moduleInput: SwitchControlModuleInput?, with control: CameraControl) {
        if let moduleInput = moduleInput {
            moduleInput.updateSwitch(for: control)
            return
        }

        #if !targetEnvironment(simulator)
        liveApplier.applyControlIfNeeded(control)
        #endif

        syncWhiteBalanceControls(with: control)
    }

    // MARK: - Arrange control
    func setupArrangeControl() {
        let action: (() -> Void) = { [weak self] in
            self?.changeArrangeMode()
        }
        
        let controlValue = ArrangeCameraControl(action: action)
        settingsStorage.store(controlValue)
        
        arrangeModuleInput?.setupSwitch(for: controlValue)
        settingsStorage.store(controlValue)
    }
    
    func changeArrangeMode() {
        arrangeService.isArrangeModeActivated.toggle()
        updateArrangeModeAppearance()
        
        arrangeService.isArrangeModeActivated ? camera.pauseSession() : camera.startSession()
    }
    
    func updateArrangeModeAppearance() {
        view.setArrangeMode(active: arrangeService.isArrangeModeActivated)
        allSwitchModuleInputs.forEach({ $0?.setArrangeModeActive(arrangeService.isArrangeModeActivated) })
        emptyModuleInputMulticast.invoke({ $0?.setArrangeModeActive(arrangeService.isArrangeModeActivated) })
        
        let arrangeSwitchTitle = arrangeService.isArrangeModeActivated ? settingsStorage.arrangeControl.arrangementModeTitle : settingsStorage.arrangeControl.title
        arrangeModuleInput?.updateTitle(arrangeSwitchTitle)
    }
    
    // MARK: - Library control
    func openLibrary() {
        // The camera stays on the screen under the library, but the volume
        // buttons must not take photos there
        captureEventService.stop()
        cancelFeedback()
        router.presentLibrary(origin: view.libraryOrigin, moduleOutput: self)
    }
    
}

extension MainCameraPresenter: PaywallModuleOutput {

    func didUnlockPro() {
        // The selected preset is re-applied in full: the PRO values
        // that were skipped while locked now take effect
        applySelectedPresetIfNeeded()
    }

}

extension MainCameraPresenter: LibraryModuleOutput {

    func didCloseLibrary(isGoodVisit: Bool) {
        captureEventService.start()
        // The access to the photos can be given in the library
        lastPhotoService.start()
        presentTrialEndPaywallIfNeeded()

        if isGoodVisit {
            askForFeedbackIfNeeded()
        }
    }

}

extension MainCameraPresenter: ManagePresetsModuleOutput {

    func didUpdatePresets() {
        setupSelectPresetControl()
    }

}

extension MainCameraPresenter: ControlsListModuleOutput {
    
    func didUpdate(control: ControlType) {
        reloadArrangedControls()
    }

    func reloadArrangedControls() {
        let sections = moduleBuilder.buildSections(for: arrangeService.controlArrangement)
        view.setup(with: sections)
    
        lightModuleInput?.setupSwitch(for: settingsStorage.flashControl)
        formModuleInput?.setupSwitch(for: settingsStorage.formControl)
        deviceModuleInput?.setupSwitch(for: settingsStorage.deviceControl)
        formatModuleInput?.setupSwitch(for: settingsStorage.formatControl)
        zoomModuleInput?.setupSwitch(for: settingsStorage.zoomControl)
        focusModuleInput?.setupSwitch(for: settingsStorage.focusControl)
        exposureModuleInput?.setupSwitch(for: settingsStorage.exposureControl)
        isoModuleInput?.setupSwitch(for: settingsStorage.isoControl)
        // The camera already has this white balance: only the views are rebuilt
        isSyncingWhiteBalanceControls = true
        whiteBalanceModuleInput?.setupSwitch(for: settingsStorage.whiteBalanceControl)
        whiteBalancePresetModuleInput?.setupSwitch(for: settingsStorage.whiteBalancePresetControl)
        isSyncingWhiteBalanceControls = false
        frameModuleInput?.setupSwitch(for: settingsStorage.frameControl)
        borderColorModuleInput?.setupSwitch(for: settingsStorage.borderColorControl)
        borderColorModuleInput?.setEnabled(settingsStorage.frameControl?.isActive ?? false)
        noiseModuleInput?.setupSwitch(for: settingsStorage.noiseControl)
        contrastModuleInput?.setupSwitch(for: settingsStorage.contrastControl)
        redModuleInput?.setupSwitch(for: settingsStorage.redControl)
        greenModuleInput?.setupSwitch(for: settingsStorage.greenControl)
        blueModuleInput?.setupSwitch(for: settingsStorage.blueControl)
        blackWhiteModuleInput?.setupSwitch(for: settingsStorage.blackWhiteControl)

        for (type, control) in settingsStorage.recipeControls {
            recipeModuleInputs[type]?.value?.setupSwitch(for: control)
        }

        setupSavePresetControl()
        setupSelectPresetControl()
        setupManagePresetsControl()
        setupLibraryControl()
        setupArrangeControl()
        setupUIControl()
        
        updateArrangeModeAppearance()

        // The rebuilt control modules know nothing of the live values yet
        applyLiveValueTitles()
    }
    
}

extension MainCameraPresenter: CaptureEventListeningServiceOutput {

    func didReceiveCaptureEvent() {
        captureTrigger = .button
        camera.capturePhoto()
    }

}
