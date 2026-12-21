//
//  CameraConfiguration.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit
import AVFoundation

protocol CameraConfiguration: AnyObject {
    var settings: CameraSettings { get }
    var availableDevices: [AvailableVideoDevice] { get }
    
    func configure()
    func startSession()
    func pauseSession()
    
    func changeDevice(_ device: AvailableVideoDevice.DeviceType)
    func setZoomFactor(_ zoomFactor: CGFloat)
    
    func setAutoFocus()
    func setLockedFocus(with lensPosition: CGFloat)

    /// Focuses and exposes for a point of the preview layer. Locked, the
    /// result stays until the next call; otherwise the camera returns to
    /// its own choice when the scene changes
    func focus(atLayerPoint layerPoint: CGPoint, isLocked: Bool)
    /// Returns focus and exposure to the center of the frame
    func resetFocusPoint()
    
    func setAutoExposure()
    func setCustomExposure(_ duration: CMTime)
    
    func setAutoISO()
    func setCustomISO(_ iso: Float)
    
    func setAutoWhiteBalance()
    /// tint == nil keeps the tint the camera currently uses
    func setCustomWhiteBalance(_ kelvinTemp: Int, tint: Float?)
    
    func updatePhotoFormat()

    func capturePhoto()

    var previewFrameDelegate: AVCaptureVideoDataOutputSampleBufferDelegate? { get set }
    func setLivePreviewEffects(active: Bool)
}

class CameraConfigurationImplementation: NSObject, CameraConfiguration {
    
    weak var view: CameraViewConfiguration!
    weak var output: CameraConfigurationOutput!
    
    var settingsStorage: CameraSettingsStorage!
    var whiteBalanceService: WhiteBalanceCalculatingService!
    var stepByStepApplier: CameraStepByStepPostApplier!
    var analyticsService: AnalyticsService!
    
    var captureSession: AVCaptureSession!
    var wideCamera: AVCaptureDevice?
    var telephotoCamera: AVCaptureDevice?
    var ultraWideCamera: AVCaptureDevice?
    var frontFacingCamera: AVCaptureDevice?
    
    var currentDevice: AVCaptureDevice!
    
    var stillImageOutput: AVCapturePhotoOutput!

    var cameraPreviewLayer: AVCaptureVideoPreviewLayer?

    weak var previewFrameDelegate: AVCaptureVideoDataOutputSampleBufferDelegate?

    private var videoDataOutput: AVCaptureVideoDataOutput?
    private var isLivePreviewEffectsActive = false

    private enum LiveValuesConstants {
        static let reportInterval: TimeInterval = 0.25
    }

    private var liveValueObservations = [NSKeyValueObservation]()
    private var isLiveValuesReportScheduled = false
    private var reportedLiveValues: CameraLiveValues?
    private let previewEffectsQueue = DispatchQueue(label: "preview-effects", qos: .userInteractive)
    
    var settings: CameraSettings {
        #if targetEnvironment(simulator)
        return CameraSettings.simulatorSettings
        #endif
        
        let minISO = currentDevice.activeFormat.minISO
        let maxISO = currentDevice.activeFormat.maxISO
        
        let minExposure = currentDevice.activeFormat.minExposureDuration
        let maxExposure = currentDevice.activeFormat.maxExposureDuration
        
        let isFlashAvailable = currentDevice.isFlashAvailable
        
        let minZoom = currentDevice.minAvailableVideoZoomFactor
        let maxZoom = currentDevice.maxAvailableVideoZoomFactor
        
        let isLockedFocusSupported = currentDevice.isFocusModeSupported(.locked)
        let isAutoFocusSupported = currentDevice.isFocusModeSupported(.autoFocus)
        
        let minLensPosition: CGFloat = 0.0
        let maxLensPosition: CGFloat = 1.0
        
        let isAutoExposureSupported = currentDevice.isExposureModeSupported(.continuousAutoExposure)
        let isCustomExposureSupported = currentDevice.isExposureModeSupported(.custom)
        
        let isLockedWhiteBalanceSupported = currentDevice.isWhiteBalanceModeSupported(.locked)
        let maxWhiteBalanceGain = currentDevice.maxWhiteBalanceGain
                                
        let settings: CameraSettings = .init(minISO: minISO,
                                             maxISO: maxISO,
                                             isAutoExposureSupported: isAutoExposureSupported,
                                             isCustomExposureSupported: isCustomExposureSupported,
                                             minExposure: minExposure,
                                             maxExposure: maxExposure,
                                             minZoom: minZoom,
                                             maxZoom: maxZoom,
                                             isLockedFocusSupported: isLockedFocusSupported,
                                             isAutoFocusSupported: isAutoFocusSupported,
                                             minLensPosition: minLensPosition,
                                             maxLensPosition: maxLensPosition,
                                             maxWhiteBalanceGain: maxWhiteBalanceGain,
                                             isLockedWhiteBalanceSupported: isLockedWhiteBalanceSupported,
                                             isFlashAvailable: isFlashAvailable)
        
        return settings
    }
    
    var availableDevices: [AvailableVideoDevice] {
        var devices = [AvailableVideoDevice]()
        
        if let wide = wideCamera {
            devices.append(AvailableVideoDevice(type: .wide, captureDevice: wide.deviceType))
        }
        
        if let telephoto = telephotoCamera {
            devices.append(AvailableVideoDevice(type: .telephoto, captureDevice: telephoto.deviceType))
        }
        
        if let ultraWide = ultraWideCamera {
            devices.append(AvailableVideoDevice(type: .ultraWide, captureDevice: ultraWide.deviceType))
        }
        
        if let front = frontFacingCamera {
            devices.append(AvailableVideoDevice(type: .front, captureDevice: front.deviceType))
        }
        
        return devices
    }
    
    func configure() {
        #if !targetEnvironment(simulator)
        // Preset the session for taking photo in full resolution
        captureSession = AVCaptureSession()
        captureSession.sessionPreset = .photo

        if FeatureFlags.isNewPipelineEnabled {
            // The new pipeline reads frames and photos as sRGB codes,
            // so the session must not switch the camera to Display P3
            captureSession.automaticallyConfiguresCaptureDeviceForWideColor = false
        }
        
        // Get the front and back-facing camera for taking photos
        let deviceDiscoverySession = AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera,
                                                                                    .builtInTelephotoCamera,
                                                                                    .builtInUltraWideCamera,
                                                                                    .builtInDualCamera],
                                                                      mediaType: AVMediaType.video,
                                                                      position: .unspecified)
        
        for device in deviceDiscoverySession.devices {
            if device.position == .front {
                frontFacingCamera = device
                continue
            }
            
            switch device.deviceType {
            case .builtInWideAngleCamera:
                wideCamera = device
            case .builtInTelephotoCamera:
                telephotoCamera = device
            case .builtInUltraWideCamera:
                ultraWideCamera = device
            default:
                break
            }
        }
        
        currentDevice = wideCamera
        
        
        // Configure the session with the output for capturing still images
        stillImageOutput = AVCapturePhotoOutput()
        
        guard let captureDeviceInput = try? AVCaptureDeviceInput(device: currentDevice) else {
            return
        }
        
        // Configure the session with the input and the output devices
        captureSession.addInput(captureDeviceInput)
        captureSession.addOutput(stillImageOutput)
        applyPhotoOutputCapabilities()

        // Provide frames for the live effects preview. The connection stays
        // disabled until at least one live effect is activated
        let videoOutput = AVCaptureVideoDataOutput()
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(previewFrameDelegate, queue: previewEffectsQueue)

        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
            videoDataOutput = videoOutput
            applyPreviewEffectsConnectionState()
        }
        
        // Provide a camera preview
        cameraPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        cameraPreviewLayer?.videoGravity = AVLayerVideoGravity.resizeAspectFill
        view.setupCameraLayer(cameraPreviewLayer!)

        observeLiveValues()

        NotificationCenter.default.addObserver(self,
                                               selector: #selector(subjectAreaDidChange),
                                               name: .AVCaptureDeviceSubjectAreaDidChange,
                                               object: nil)
        #endif
    }
    
    func startSession() {
        self.view.setCameraLayer(hidden: false)
        #if !targetEnvironment(simulator)
        DispatchQueue.global(qos: .userInitiated).async {
            self.captureSession.commitConfiguration()
            self.captureSession.startRunning()
        }
        #endif
    }
    
    func pauseSession() {
        self.view.setCameraLayer(hidden: true)
        #if !targetEnvironment(simulator)
        DispatchQueue.global(qos: .userInitiated).async {
            self.captureSession.stopRunning()
        }
        #endif
    }
    
    func changeDevice(_ device: AvailableVideoDevice.DeviceType) {
        var tempDevice: AVCaptureDevice?
        
        switch device {
        case .wide:
            tempDevice = wideCamera
        case .telephoto:
            tempDevice = telephotoCamera
        case .ultraWide:
            tempDevice = ultraWideCamera
        case .front:
            tempDevice = frontFacingCamera
        }
        
        if tempDevice == currentDevice {
            return
        }
        
        guard let device = tempDevice,
              let captureDeviceInput = try? AVCaptureDeviceInput(device: device) else {
            return
        }
        
        captureSession.inputs.forEach({ captureSession.removeInput($0) })
        captureSession.addInput(captureDeviceInput)
        currentDevice = device

        // A new input resets what the photo output can deliver
        applyPhotoOutputCapabilities()

        // Swapping the input recreates the video data output connection,
        // so its state must be applied again
        applyPreviewEffectsConnectionState()

        observeLiveValues()

        output.didChangeInputDevice()
    }

    /// Auto exposure and white balance change all the time: the output
    /// gets the current values, but not on every frame
    private func observeLiveValues() {
        guard let device = currentDevice else {
            return
        }

        let handler: () -> Void = { [weak self] in
            DispatchQueue.main.async {
                self?.scheduleLiveValuesReport()
            }
        }

        liveValueObservations = [
            device.observe(\.iso) { _, _ in handler() },
            device.observe(\.exposureDuration) { _, _ in handler() },
            device.observe(\.deviceWhiteBalanceGains) { _, _ in handler() }
        ]

        scheduleLiveValuesReport()
    }

    private func scheduleLiveValuesReport() {
        guard !isLiveValuesReportScheduled else {
            return
        }

        isLiveValuesReportScheduled = true

        DispatchQueue.main.asyncAfter(deadline: .now() + LiveValuesConstants.reportInterval) { [weak self] in
            self?.isLiveValuesReportScheduled = false
            self?.reportLiveValues()
        }
    }

    private func reportLiveValues() {
        guard let device = currentDevice else {
            return
        }

        // Gains outside the valid range can not be converted to a temperature
        let gains = whiteBalanceService.normalize(gains: device.deviceWhiteBalanceGains, for: device)
        let values = CameraLiveValues(iso: device.iso,
                                      exposureDuration: device.exposureDuration.seconds,
                                      whiteBalanceTemperature: device.temperatureAndTintValues(for: gains).temperature)

        guard values != reportedLiveValues else {
            return
        }

        reportedLiveValues = values
        output.didChangeLiveValues(values)
    }

    func setLivePreviewEffects(active: Bool) {
        #if !targetEnvironment(simulator)
        isLivePreviewEffectsActive = active
        applyPreviewEffectsConnectionState()
        #endif
    }

    private func applyPreviewEffectsConnectionState() {
        guard let connection = videoDataOutput?.connection(with: .video) else {
            return
        }

        if connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }

        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = currentDevice?.position == .front
        }

        connection.isEnabled = isLivePreviewEffectsActive
    }
    
    func setZoomFactor(_ zoomFactor: CGFloat) {
        do {
            try currentDevice.lockForConfiguration()
            currentDevice.videoZoomFactor = zoomFactor
            currentDevice.unlockForConfiguration()
        } catch let error {
            print(error)
        }
    }
    
    func setAutoFocus() {
        do {
            try currentDevice.lockForConfiguration()
            currentDevice.focusMode = .autoFocus
            currentDevice.unlockForConfiguration()
        } catch let error {
            print(error)
        }
    }
    
    func setLockedFocus(with lensPosition: CGFloat) {
        do {
            try currentDevice.lockForConfiguration()
            currentDevice.setFocusModeLocked(lensPosition: Float(lensPosition))
            currentDevice.unlockForConfiguration()
        } catch let error {
            print(error)
        }
    }
    
    func focus(atLayerPoint layerPoint: CGPoint, isLocked: Bool) {
        guard let device = currentDevice, let previewLayer = cameraPreviewLayer else {
            return
        }

        let devicePoint = previewLayer.captureDevicePointConverted(fromLayerPoint: layerPoint)

        do {
            try device.lockForConfiguration()

            if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(.autoFocus) {
                device.focusPointOfInterest = devicePoint
                device.focusMode = .autoFocus
            }

            // Manual shutter speed and ISO stay as the user set them
            if device.exposureMode != .custom, device.isExposurePointOfInterestSupported {
                // Locked, the exposure is measured once and then kept
                let lockedMode: AVCaptureDevice.ExposureMode = device.isExposureModeSupported(.autoExpose) ? .autoExpose : .locked

                device.exposurePointOfInterest = devicePoint
                device.exposureMode = isLocked ? lockedMode : .continuousAutoExposure
            }

            device.isSubjectAreaChangeMonitoringEnabled = !isLocked
            device.unlockForConfiguration()
        } catch let error {
            Logger.shared.log(error)
        }
    }

    func resetFocusPoint() {
        guard let device = currentDevice else {
            return
        }

        let center = CGPoint(x: 0.5, y: 0.5)

        do {
            try device.lockForConfiguration()

            if device.isFocusPointOfInterestSupported {
                device.focusPointOfInterest = center
            }

            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }

            if device.exposureMode != .custom {
                if device.isExposurePointOfInterestSupported {
                    device.exposurePointOfInterest = center
                }

                device.exposureMode = .continuousAutoExposure
            }

            device.isSubjectAreaChangeMonitoringEnabled = false
            device.unlockForConfiguration()
        } catch let error {
            Logger.shared.log(error)
        }
    }

    /// The scene has changed since the tap: the tapped point means nothing now
    @objc private func subjectAreaDidChange(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, notification.object as? AVCaptureDevice === self.currentDevice else {
                return
            }

            self.resetFocusPoint()
            self.output.didLoseFocusPoint()
        }
    }

    func setAutoExposure() {
        guard currentDevice.exposureMode != .continuousAutoExposure else {
            return
        }
        
        do {
            try currentDevice.lockForConfiguration()
            currentDevice.exposureMode = .continuousAutoExposure
            currentDevice.unlockForConfiguration()
            output.didSetAutoExposure()
        } catch let error {
            print(error)
        }
    }
    
    func setCustomExposure(_ duration: CMTime) {
        do {
            try currentDevice.lockForConfiguration()
            let currentISO = AVCaptureDevice.currentISO
            currentDevice.setExposureModeCustom(duration: duration, iso: currentISO)
            currentDevice.unlockForConfiguration()
        } catch let error {
            print(error)
        }
    }
    
    func setAutoISO() {
        guard currentDevice.exposureMode != .continuousAutoExposure else {
            return
        }
        
        do {
            try currentDevice.lockForConfiguration()
            currentDevice.exposureMode = .continuousAutoExposure
            currentDevice.unlockForConfiguration()
            output.didSetAutoISO()
        } catch let error {
            print(error)
        }
    }
    
    func setCustomISO(_ iso: Float) {
        do {
            try currentDevice.lockForConfiguration()
            let currentDuration = AVCaptureDevice.currentExposureDuration
            currentDevice.setExposureModeCustom(duration: currentDuration, iso: iso)
            currentDevice.unlockForConfiguration()
        } catch let error {
            print(error)
        }
    }
    
    func setAutoWhiteBalance() {
        do {
            try currentDevice.lockForConfiguration()
            
            if currentDevice.isWhiteBalanceModeSupported(.autoWhiteBalance) {
                currentDevice.whiteBalanceMode = .autoWhiteBalance
            } else {
                currentDevice.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            
            currentDevice.unlockForConfiguration()
        } catch let error {
            print(error)
        }
    }
    
    func setCustomWhiteBalance(_ kelvinTemp: Int, tint: Float?) {
        do {
            try currentDevice.lockForConfiguration()
            
            let currentTint = currentDevice.temperatureAndTintValues(for: currentDevice.deviceWhiteBalanceGains).tint
            let gains = currentDevice.deviceWhiteBalanceGains(for: .init(temperature: Float(kelvinTemp), tint: tint ?? currentTint))
            let normalizedGains = whiteBalanceService.normalize(gains: gains, for: currentDevice)
            
            currentDevice.setWhiteBalanceModeLocked(with: normalizedGains)
            currentDevice.unlockForConfiguration()
        } catch let error {
            print(error)
        }
    }
    
    func updatePhotoFormat() {
        output.didChangePhotoFormat()
    }
    
    func capturePhoto() {
        var photoSettings: AVCapturePhotoSettings!
        
        switch settingsStorage.formatControl.photoFormat {
        case .jpeg:
            photoSettings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        case .heic:
            photoSettings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.hevc])
        case .raw:
            photoSettings = makeRAWPhotoSettings(prefersProRAW: false)
        case .proRaw:
            photoSettings = makeRAWPhotoSettings(prefersProRAW: true)
        }

        photoSettings.flashMode = settingsStorage.flashControl.flashMode
        photoSettings.photoQualityPrioritization = .speed

        if #available(iOS 16.0, *), FeatureFlags.isNewPipelineEnabled {
            // Only ProRAW is taken at the full sensor resolution (48 MP
            // where the camera has it), the other formats stay at 12 MP
            let isProRAW = AVCapturePhotoOutput.isAppleProRAWPixelFormat(photoSettings.rawPhotoPixelFormatType)

            if let dimensions = photoDimensions(largest: isProRAW) {
                photoSettings.maxPhotoDimensions = dimensions
            }
        } else {
            photoSettings.isHighResolutionPhotoEnabled = true
            stillImageOutput.isHighResolutionCaptureEnabled = true
        }

        stillImageOutput.capturePhoto(with: photoSettings, delegate: self)
    }

    /// Bayer RAW or Apple ProRAW, whichever is asked for and available.
    /// A camera without RAW gets a regular HEIC photo instead
    private func makeRAWPhotoSettings(prefersProRAW: Bool) -> AVCapturePhotoSettings {
        let formats = stillImageOutput.availableRawPhotoPixelFormatTypes
        let proRAWFormat = formats.first(where: { AVCapturePhotoOutput.isAppleProRAWPixelFormat($0) })
        let bayerFormat = formats.first(where: { AVCapturePhotoOutput.isBayerRAWPixelFormat($0) })
        let processedFormat = [AVVideoCodecKey: AVVideoCodecType.hevc]

        guard let rawFormat = prefersProRAW ? (proRAWFormat ?? bayerFormat) : (bayerFormat ?? proRAWFormat) else {
            Logger.shared.log("CameraConfiguration: RAW is not available on this camera")
            return AVCapturePhotoSettings(format: processedFormat)
        }

        if FeatureFlags.isNewPipelineEnabled {
            // The pipeline develops the DNG itself,
            // so a processed companion is not captured
            return AVCapturePhotoSettings(rawPixelFormatType: rawFormat)
        }

        return AVCapturePhotoSettings(rawPixelFormatType: rawFormat, processedFormat: processedFormat)
    }

    /// With the new pipeline the photo output offers ProRAW and the largest
    /// photo of the active camera format. Must be called again after the
    /// session input changes
    private func applyPhotoOutputCapabilities() {
        guard FeatureFlags.isNewPipelineEnabled else {
            return
        }

        // ProRAW pixel formats are listed only while ProRAW is enabled
        stillImageOutput.isAppleProRAWEnabled = stillImageOutput.isAppleProRAWSupported

        if #available(iOS 16.0, *), let largest = photoDimensions(largest: true) {
            stillImageOutput.maxPhotoDimensions = largest
        }
    }

    /// One of the photo sizes the active format supports: the largest, or
    /// the largest that still counts as a regular 12 MP photo
    @available(iOS 16.0, *)
    private func photoDimensions(largest: Bool) -> CMVideoDimensions? {
        let regularPixelCount = 12_500_000
        let pixelCount: (CMVideoDimensions) -> Int = { Int($0.width) * Int($0.height) }
        let supported = currentDevice.activeFormat.supportedMaxPhotoDimensions
            .sorted(by: { pixelCount($0) < pixelCount($1) })

        if largest {
            return supported.last
        }

        return supported.last(where: { pixelCount($0) <= regularPixelCount }) ?? supported.first
    }
    
}

extension CameraConfigurationImplementation: AVCapturePhotoCaptureDelegate {
    
    func photoOutput(_ output: AVCapturePhotoOutput,
                     willBeginCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput,
                     willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        // dispose system shutter sound
        AudioServicesDisposeSystemSoundID(1108)
        
        self.output.willCapture()
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        self.output.didCapture()
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        guard error == nil else {
            Logger.shared.log(error, descriptions: "CameraConfiguration: cannot process the photo")
            analyticsService.track(error: .processingFailed)
            return
        }
         
        stepByStepApplier.finishProcessingPhoto(for: output, didFinishProcessingPhoto: photo)
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
                     error: Error?) {
        guard error == nil else {
            Logger.shared.log(error, descriptions: "CameraConfiguration: cannot finish the capture")
            analyticsService.track(error: .captureFailed)
            return
        }
        
        stepByStepApplier.finishCapture(for: output, didFinishCaptureFor: resolvedSettings)
    }
}
