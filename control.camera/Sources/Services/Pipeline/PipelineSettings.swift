//
//  PipelineSettings.swift
//  control.camera
//

import Foundation
import CoreGraphics

/// Everything one frame needs from the camera controls: the recipe plus
/// the effects that stay outside the recipe graph. A value snapshot, so it
/// can be taken on the main thread and read on any queue
struct PipelineSettings {

    var recipe = Recipe.neutral

    /// Red, green and blue curves; contrast lives in the recipe
    var channels = CurveColorCorrection(contrast: 0, red: 0, green: 0, blue: 0)
    var isBlackWhiteActive = false

    /// Width / height of the selected form
    var aspectRatio: CGFloat = FormCameraControl.PhotoAspectRatio.threeByFour.aspectRatio
    /// The part of the photo to keep, 0...1 from the top left corner.
    /// nil takes the middle of the photo in `aspectRatio`
    var cropRect: CGRect?
    /// Percent of the shorter side, 0 when the frame is off
    var frameRelativeWidth: CGFloat = 0
    var frameColor: CGColor = BorderColorCameraControl.BorderColor.white.cgColor

    /// Nothing would change the pixels of a 3:4 photo
    var isNeutral: Bool {
        var effects = recipe
        effects.whiteBalance = nil

        return effects == .neutral
            && channels.isNeutral
            && !isBlackWhiteActive
            && frameRelativeWidth == 0
            && cropRect == nil
            && aspectRatio == FormCameraControl.PhotoAspectRatio.threeByFour.aspectRatio
    }

}

extension PipelineSettings {

    /// Main thread only: reads the control models
    init(storage: CameraSettingsStorage) {
        if let contrastControl = storage.contrastControl {
            recipe.contrast = Float(contrastControl.normalizedLevel)
        }

        if let noiseControl = storage.noiseControl, noiseControl.isActive {
            recipe.grainAmount = Float(noiseControl.grainIntensity)
            recipe.grainSize = Float(noiseControl.grainSize)
        }

        for (type, control) in storage.recipeControls {
            recipe.setLevel(Float(control.selectedLevel), for: type)
        }

        // The film replaces the neutral look; the Look dial keeps its strength
        if let film = storage.film {
            recipe.look = film
        }

        if let preset = storage.whiteBalancePresetControl?.preset {
            recipe.whiteBalance = Recipe.WhiteBalance(temperature: Float(preset.temperature), tint: preset.tint)
        } else if case .locked(let kelvinTemp)? = storage.whiteBalanceControl?.whiteBalanceType {
            recipe.whiteBalance = Recipe.WhiteBalance(temperature: Float(kelvinTemp), tint: nil)
        }

        channels = CurveColorCorrection(contrast: 0,
                                        red: storage.redControl?.normalizedLevel ?? 0,
                                        green: storage.greenControl?.normalizedLevel ?? 0,
                                        blue: storage.blueControl?.normalizedLevel ?? 0)
        isBlackWhiteActive = storage.blackWhiteControl?.isActive ?? false

        if let formControl = storage.formControl {
            aspectRatio = formControl.aspectRatio.aspectRatio
        }

        if let frameControl = storage.frameControl, frameControl.isActive {
            frameRelativeWidth = frameControl.selectedWidth
        }

        if let borderColorControl = storage.borderColorControl {
            frameColor = borderColorControl.selectedColor.cgColor
        }
    }

}
