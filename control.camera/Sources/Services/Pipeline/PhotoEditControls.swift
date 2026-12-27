//
//  PhotoEditControls.swift
//  control.camera
//

import CoreGraphics
import Foundation

/// Turns the edit of an opened photo into the controls of the board and back.
/// Main thread only, like the control models
struct PhotoEditControls {

    static let originalForm = "Original"
    static let asShotTitle = "As Shot"

    private enum Constants {
        static let wholePhoto = CGRect(x: 0.0, y: 0.0, width: 1.0, height: 1.0)
        static let maximumZoom: CGFloat = 5.0
        static let portraitForms = ["3:4", "10:16", "9:16", "1:1"]
        static let landscapeForms = ["4:3", "16:10", "16:9", "1:1"]

        static let temperatureRange = RangeControlValue(min: 2_000, max: 10_000, step: 200, selected: nil)
        /// A photo that is not RAW does not say its temperature: only warmer or cooler
        static let warmthRange = RangeControlValue(min: -10, max: 10, step: 1, selected: nil)
        /// The eye sees equal steps in mireds and not in kelvins
        static let miredsPerStep: Float = 10.0
        static let miredsInKelvin: Float = 1_000_000.0

        /// What the films set. A new preset always takes the place of these values
        static let filmKeys: Set<String> = [PresetConstants.filmKey, ControlType.noise.rawValue,
                                            ControlType.halation.rawValue, ControlType.bloom.rawValue]
    }

    let presetMapper: PresetMapper
    let presetsStorage: PresetsStorage
    let photo: PreviewedPhoto

    // MARK: - Edit

    /// - Parameter adjustment: nil when the photo has no look that the app can read
    func makeOpeningEdit(from adjustment: PhotoAdjustment?) -> PhotoAdjustment {
        guard var edit = adjustment else {
            return PhotoAdjustment(values: [ControlType.form.rawValue: .string(Self.originalForm)],
                                   cropRect: Constants.wholePhoto)
        }

        // Only the editor sets the crop, so these values are right from the camera
        if edit.cropRect == nil {
            edit.shotValues = edit.values
        }

        // The camera leaves out its base form and always keeps the middle of the photo
        if edit.values[ControlType.form.rawValue] == nil {
            edit.values[ControlType.form.rawValue] = .string(FormCameraControl.PhotoAspectRatio.threeByFour.rawValue)
        }

        if edit.cropRect == nil {
            edit.cropRect = cropRect(for: formName(of: edit))
        }

        return edit
    }

    func makeSettings(for edit: PhotoAdjustment) -> PipelineSettings {
        let storage = CameraSettingsStorageImplementation()

        presetMapper.presetableControlTypes
            .compactMap({ presetMapper.makeControl(for: $0, from: edit.values[$0.rawValue]) })
            .forEach(storage.store)
        storage.film = film(of: edit)

        var settings = PipelineSettings(storage: storage)
        settings.cropRect = edit.cropRect

        return settings
    }

    /// The photo without any edit
    func makeOriginalSettings() -> PipelineSettings {
        var settings = PipelineSettings()
        settings.cropRect = Constants.wholePhoto

        return settings
    }

    // MARK: - Controls

    /// - Returns: nil for a control without a value
    func makeControl(for type: ControlType, from edit: PhotoAdjustment) -> CameraControl? {
        switch type {
        case .exposureValue:
            return RecipeCameraControl(type: type, selected: CGFloat(exposureLevel(of: edit)))
        case .form:
            return makeFormControl(for: edit)
        case .whiteBalance:
            return makeTemperatureControl(for: edit)
        case .whiteBalancePreset:
            let control = WhiteBalancePresetCameraControl()
            let names = ArrayControlValue(array: WhiteBalancePreset.allCases.map({ $0.rawValue }),
                                          selected: whiteBalancePreset(of: edit)?.rawValue)
            control.valueType = .arrayWithDefault(ArrayWithDefaultControlValue(defaultValue: Self.asShotTitle,
                                                                               array: names))

            return control
        case .selectPreset:
            return SelectPresetCameraControl(presetNames: presets.map({ $0.name }),
                                             selected: selectedPreset(of: edit)?.name)
        default:
            return presetMapper.makeControl(for: type, from: edit.values[type.rawValue])
        }
    }

    func apply(_ control: CameraControl, to edit: inout PhotoAdjustment) {
        switch control.controlType {
        case .exposureValue where photo.isRAW:
            // What the camera has set stays after the development, or the photo
            // would change its look as soon as it is opened
            guard let control = control as? RecipeCameraControl else { return }

            var recipe = Recipe.neutral
            recipe.setLevel(Float(control.selectedLevel), for: .exposureValue)
            let exposure = recipe.exposure - shotExposure(of: edit)
            changeDevelopment(of: &edit, { $0.exposure = exposure })
        case .form:
            guard case let .array(value) = control.valueType, let name = value.selected else { return }

            setForm(name, in: &edit)
        case .whiteBalance:
            guard case let .rangeWithDefault(value) = control.valueType else { return }

            let temperature = value.range.selected.map({ photo.isRAW ? Float($0) : temperature(forWarmth: Float($0)) })
            changeDevelopment(of: &edit, {
                $0.whiteBalance = temperature
                    .flatMap({ !photo.isRAW && $0 == PhotoSource.referenceTemperature ? nil : $0 })
                    .map({ Recipe.WhiteBalance(temperature: $0, tint: nil) })
            })
        case .whiteBalancePreset:
            guard let control = control as? WhiteBalancePresetCameraControl else { return }

            changeDevelopment(of: &edit, {
                $0.whiteBalance = control.preset.map({ Recipe.WhiteBalance(temperature: Float($0.temperature), tint: $0.tint) })
            })
        default:
            // The mapper knows the base values and leaves them out
            let storage = CameraSettingsStorageImplementation()
            storage.store(control)
            edit.values[control.controlType.rawValue] = presetMapper.snapshot(from: storage)[control.controlType.rawValue]
        }
    }

    /// The value differs from the photo without any edit
    func isChanged(_ type: ControlType, in edit: PhotoAdjustment) -> Bool {
        switch type {
        case .exposureValue:
            return exposureLevel(of: edit) != 0.0
        case .form:
            return edit.cropRect != Constants.wholePhoto
        case .whiteBalance:
            return edit.development?.whiteBalance != nil && whiteBalancePreset(of: edit) == nil
        case .whiteBalancePreset:
            return whiteBalancePreset(of: edit) != nil
        case .selectPreset:
            return selectedPreset(of: edit) != nil
        default:
            return edit.values[type.rawValue] != nil
        }
    }

}

// MARK: - Presets
extension PhotoEditControls {

    var presets: [CameraPreset] {
        return presetsStorage.builtInPresets + presetsStorage.presets
    }

    func selectedPreset(of edit: PhotoAdjustment) -> CameraPreset? {
        if let preset = presets.first(where: { $0.id == edit.presetId }) {
            return preset
        }

        guard let film = edit.values[PresetConstants.filmKey] else { return nil }

        return presetsStorage.builtInPresets.first(where: { $0.values[PresetConstants.filmKey] == film })
    }

    /// The values of the previous preset go away with it, the rest of the dials stay
    /// - Parameter preset: nil for "Off"
    func apply(_ preset: CameraPreset?, to edit: inout PhotoAdjustment) {
        let newValues = preset?.values ?? [:]
        let changedKeys = Constants.filmKeys
            .union(selectedPreset(of: edit).map({ Set($0.values.keys) }) ?? [])
            .union(newValues.keys)

        edit.presetId = preset?.id
        edit.values[PresetConstants.filmKey] = newValues[PresetConstants.filmKey]

        for type in presetMapper.presetableControlTypes where changedKeys.contains(type.rawValue) {
            switch type {
            case .whiteBalance, .whiteBalancePreset:
                changeDevelopment(of: &edit, { $0.whiteBalance = whiteBalance(in: newValues) })
            case .form:
                setForm(form(in: newValues), in: &edit)
            default:
                presetMapper.makeControl(for: type, from: newValues[type.rawValue]).map({ apply($0, to: &edit) })
            }
        }
    }

    /// Without PRO a film changes nothing, and the other presets come without their PRO values
    func applyFreeValues(of preset: CameraPreset, to edit: inout PhotoAdjustment) {
        guard preset.values[PresetConstants.filmKey] == nil else { return }

        var preset = preset
        preset.values = preset.values.filter({ !PresetConstants.isProKey($0.key) })
        apply(preset, to: &edit)
    }

    /// The PRO values that a photo already has stay without the subscription,
    /// but they can only be reset
    func addsProValues(_ edit: PhotoAdjustment, to previousEdit: PhotoAdjustment) -> Bool {
        return edit.values.contains(where: {
            PresetConstants.isProKey($0.key) && previousEdit.values[$0.key] != $0.value
        })
    }

    /// The controls whose own values, not the ones of a preset, are different in the two edits
    func controlsSetByUser(in edit: PhotoAdjustment, since opening: PhotoAdjustment) -> Set<ControlType> {
        let values = ownValues(of: edit)
        let openingValues = ownValues(of: opening)
        let changedKeys = Set(values.keys).union(openingValues.keys).filter({ values[$0] != openingValues[$0] })
        var controls = Set(changedKeys.compactMap({ ControlType(rawValue: $0) }))

        if hasSameForm(edit, opening), edit.cropRect != opening.cropRect {
            controls.insert(.form)
        }

        return controls
    }

    /// What the controls show, as the camera would have saved it
    func makePresetValues(from edit: PhotoAdjustment) -> [String: PresetValue] {
        var values = edit.values
        let level = exposureLevel(of: edit)
        let form = cameraForm(formName(of: edit))

        values[ControlType.exposureValue.rawValue] = level == 0.0 ? nil : .number(CGFloat(level))
        // The camera has no "Original", and its base form is not a part of a preset
        values[ControlType.form.rawValue] = form == Self.originalForm
            || form == FormCameraControl.PhotoAspectRatio.threeByFour.rawValue ? nil : .string(form)

        let preset = whiteBalancePreset(of: edit)
        let temperature = preset == nil ? edit.development?.whiteBalance?.temperature : nil
        values[ControlType.whiteBalancePreset.rawValue] = preset.map({ .string($0.rawValue) })
        values[ControlType.whiteBalance.rawValue] = temperature.map({ .number(CGFloat($0.rounded())) })

        return values
    }

}

// MARK: - Crop
extension PhotoEditControls {

    /// Width to height of the part of the photo that is kept
    func cropAspectRatio(of edit: PhotoAdjustment) -> CGFloat {
        let rect = edit.cropRect ?? Constants.wholePhoto

        return rect.width * photo.size.width / (rect.height * photo.size.height)
    }

    func hasSameForm(_ edit: PhotoAdjustment, _ otherEdit: PhotoAdjustment) -> Bool {
        return formName(of: edit) == formName(of: otherEdit)
    }

    /// The photo moves under the frame and can not leave its edges
    /// - Parameter translation: how far the photo has moved, 1 is the side of the frame
    /// - Parameter scale: how much bigger it has become
    func moveCrop(of edit: inout PhotoAdjustment, by translation: CGPoint, scale: CGFloat) {
        let largest = cropRect(for: formName(of: edit))
        let rect = edit.cropRect ?? largest
        let width = min(max(rect.width / scale, largest.width / Constants.maximumZoom), largest.width)
        let height = largest.height * width / largest.width
        let center = CGPoint(x: rect.midX - translation.x * rect.width, y: rect.midY - translation.y * rect.height)

        edit.cropRect = CGRect(x: min(max(center.x - width / 2.0, 0.0), 1.0 - width),
                               y: min(max(center.y - height / 2.0, 0.0), 1.0 - height),
                               width: width,
                               height: height)
    }

    func resetCrop(of edit: inout PhotoAdjustment) {
        edit.values[ControlType.form.rawValue] = .string(Self.originalForm)
        edit.cropRect = Constants.wholePhoto
    }

    /// The edit was made on another version of the photo, which may have other sides
    func refitCrop(of edit: inout PhotoAdjustment) {
        edit.cropRect = cropRect(for: formName(of: edit))
    }

}

// MARK: - Private
private extension PhotoEditControls {

    func changeDevelopment(of edit: inout PhotoAdjustment, _ change: (inout PhotoDevelopment) -> Void) {
        var development = edit.development ?? PhotoDevelopment()
        change(&development)
        edit.development = development == PhotoDevelopment() ? nil : development
    }

    func ownValues(of edit: PhotoAdjustment) -> [String: PresetValue] {
        let presetValues = selectedPreset(of: edit)?.values ?? [:]

        return makePresetValues(from: edit).filter({ presetValues[$0.key] != $0.value })
    }

    func film(of edit: PhotoAdjustment) -> PipelineLook? {
        guard case .string(let name)? = edit.values[PresetConstants.filmKey] else { return nil }

        return PipelineLook(rawValue: name)
    }

    // MARK: - Exposure

    /// In stops, as the recipe of the photo has it
    func shotExposure(of edit: PhotoAdjustment) -> Float {
        guard case .number(let level)? = edit.values[ControlType.exposureValue.rawValue] else { return 0.0 }

        var recipe = Recipe.neutral
        recipe.setLevel(Float(level), for: .exposureValue)

        return recipe.exposure
    }

    func exposureLevel(of edit: PhotoAdjustment) -> Float {
        var recipe = Recipe.neutral
        recipe.exposure = shotExposure(of: edit) + (edit.development?.exposure ?? 0.0)

        return (recipe.level(for: .exposureValue) ?? 0.0).rounded()
    }

    // MARK: - White balance

    /// Only the named presets have a tint
    func whiteBalancePreset(of edit: PhotoAdjustment) -> WhiteBalancePreset? {
        guard let whiteBalance = edit.development?.whiteBalance else { return nil }

        return WhiteBalancePreset.allCases.first(where: {
            Float($0.temperature) == whiteBalance.temperature && $0.tint == whiteBalance.tint
        })
    }

    /// In the values of a preset. nil leaves the photo as it was shot
    func whiteBalance(in values: [String: PresetValue]) -> Recipe.WhiteBalance? {
        if case .string(let name)? = values[ControlType.whiteBalancePreset.rawValue] {
            return WhiteBalancePreset(rawValue: name).map({
                Recipe.WhiteBalance(temperature: Float($0.temperature), tint: $0.tint)
            })
        }

        guard case .number(let temperature)? = values[ControlType.whiteBalance.rawValue], temperature > 0.0 else {
            return nil
        }

        return Recipe.WhiteBalance(temperature: Float(temperature), tint: nil)
    }

    func makeTemperatureControl(for edit: PhotoAdjustment) -> CameraControl {
        let range = photo.isRAW ? Constants.temperatureRange : Constants.warmthRange
        let temperature = whiteBalancePreset(of: edit) == nil ? edit.development?.whiteBalance?.temperature : nil
        let selected = temperature.map({ CGFloat(photo.isRAW ? $0 : warmth(forTemperature: $0)) })
        // The scale starts from the light the photo was shot in
        let start = photo.asShotTemperature.map({ CGFloat($0) }) ?? 0.0

        return PhotoTemperatureControl(defaultValue: Self.asShotTitle,
                                       range: RangeControlValue(min: range.min,
                                                                max: range.max,
                                                                step: range.step,
                                                                selected: selected),
                                       start: start)
    }

    func temperature(forWarmth warmth: Float) -> Float {
        guard warmth != 0.0 else { return PhotoSource.referenceTemperature }

        let reference = Constants.miredsInKelvin / PhotoSource.referenceTemperature

        return Constants.miredsInKelvin / (reference - warmth * Constants.miredsPerStep)
    }

    func warmth(forTemperature temperature: Float) -> Float {
        let mireds = Constants.miredsInKelvin / PhotoSource.referenceTemperature - Constants.miredsInKelvin / temperature

        return (mireds / Constants.miredsPerStep).rounded()
    }

    // MARK: - Form

    func formName(of edit: PhotoAdjustment) -> String {
        guard case .string(let name)? = edit.values[ControlType.form.rawValue] else { return Self.originalForm }

        return name
    }

    /// The new frame stands in the middle, as close to the photo as the previous one
    func setForm(_ name: String, in edit: inout PhotoAdjustment) {
        guard name != formName(of: edit) else { return }

        let zoom = (edit.cropRect?.width).map({ cropRect(for: formName(of: edit)).width / $0 }) ?? 1.0
        let largest = cropRect(for: name)

        edit.values[ControlType.form.rawValue] = .string(name)
        edit.cropRect = largest.insetBy(dx: largest.width * (1.0 - 1.0 / zoom) / 2.0,
                                        dy: largest.height * (1.0 - 1.0 / zoom) / 2.0)
    }

    var isLandscape: Bool {
        return photo.size.width > photo.size.height
    }

    /// The camera names the forms for a phone held upright
    func cameraForm(_ name: String) -> String {
        guard let index = Constants.landscapeForms.firstIndex(of: name) else { return name }

        return Constants.portraitForms[index]
    }

    /// In the values of a preset, turned to the side of the photo
    func form(in values: [String: PresetValue]) -> String {
        guard case .string(let name)? = values[ControlType.form.rawValue] else { return Self.originalForm }
        guard isLandscape, let index = Constants.portraitForms.firstIndex(of: name) else { return name }

        return Constants.landscapeForms[index]
    }

    func makeFormControl(for edit: PhotoAdjustment) -> CameraControl {
        let name = formName(of: edit)
        var names = [Self.originalForm]
            + (isLandscape ? Constants.landscapeForms : Constants.portraitForms)

        if !names.contains(name) {
            names.append(name)
        }

        let control = FormCameraControl()
        control.valueType = .array(ArrayControlValue(array: names, selected: name))

        return control
    }

    /// The middle of the photo in the proportions of the form
    func cropRect(for form: String) -> CGRect {
        let sides = form.split(separator: ":").compactMap({ Double($0) })

        guard sides.count == 2, sides[1] > 0.0, photo.size.width > 0.0, photo.size.height > 0.0 else {
            return Constants.wholePhoto
        }

        let rect = CroppingServiceImplementation().crop(size: photo.size, for: CGFloat(sides[0] / sides[1]))

        return CGRect(x: rect.minX / photo.size.width,
                      y: rect.minY / photo.size.height,
                      width: rect.width / photo.size.width,
                      height: rect.height / photo.size.height)
    }

}

/// WB Temp of the editor: kelvins for RAW, warmer or cooler for other photos
final class PhotoTemperatureControl: CameraControl {

    var controlType: ControlType {
        return .whiteBalance
    }

    var valueType: CameraControlValueType!
    let defaultIndex: Range<Int>.Index?

    var elementHeight: CGFloat? {
        return 24.0
    }

    /// - Parameter start: where the scale begins while the default value is selected
    init(defaultValue: String, range: RangeControlValue, start: CGFloat) {
        valueType = .rangeWithDefault(RangeWithDefaultControlValue(defaultValue: defaultValue, range: range))
        defaultIndex = range.range.indices.min(by: {
            abs(range.range[$0] - start) < abs(range.range[$1] - start)
        })
    }

}
