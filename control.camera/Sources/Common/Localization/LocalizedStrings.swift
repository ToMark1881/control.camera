//
//  LocalizedStrings.swift
//  control.camera
//

import Foundation

/// Texts of the app: `LS.<Feature>.<key>` is the key `<Feature>.<key>` of `Localizable.xcstrings`.
/// The rules are in `.claude/skills/localization`, `tools/l10n.py check` compares this file with the catalog
enum LS {

    enum Common {
        static let ok = "Common.ok".localized()
        static let cancel = "Common.cancel".localized()
        static let close = "Common.close".localized()
        static let delete = "Common.delete".localized()
        static let done = "Common.done".localized()
        static let error = "Common.error".localized()
        static let notNow = "Common.notNow".localized()
        static let reset = "Common.reset".localized()
        static let save = "Common.save".localized()
        static let checkConnection = "Common.checkConnection".localized()
    }

    enum Control {
        static let flash = "Control.flash".localized()
        static let form = "Control.form".localized()
        static let device = "Control.device".localized()
        static let zoom = "Control.zoom".localized()
        static let ui = "Control.ui".localized()
        static let library = "Control.library".localized()
        static let focus = "Control.focus".localized()
        static let exposure = "Control.exposure".localized()
        static let iso = "Control.iso".localized()
        static let whiteBalance = "Control.whiteBalance".localized()
        static let whiteBalancePreset = "Control.whiteBalancePreset".localized()
        static let shutter = "Control.shutter".localized()
        static let arrange = "Control.arrange".localized()
        static let format = "Control.format".localized()
        static let frame = "Control.frame".localized()
        static let borderColor = "Control.borderColor".localized()
        static let noise = "Control.noise".localized()
        static let contrast = "Control.contrast".localized()
        static let red = "Control.red".localized()
        static let green = "Control.green".localized()
        static let blue = "Control.blue".localized()
        static let blackWhite = "Control.blackWhite".localized()
        static let exposureValue = "Control.exposureValue".localized()
        static let gamma = "Control.gamma".localized()
        static let shoulder = "Control.shoulder".localized()
        static let lift = "Control.lift".localized()
        static let highlights = "Control.highlights".localized()
        static let shadows = "Control.shadows".localized()
        static let chrome = "Control.chrome".localized()
        static let look = "Control.look".localized()
        static let bloomLevel = "Control.bloomLevel".localized()
        static let bloom = "Control.bloom".localized()
        static let halation = "Control.halation".localized()
        static let grainSize = "Control.grainSize".localized()
        static let savePreset = "Control.savePreset".localized()
        static let selectPreset = "Control.selectPreset".localized()
        static let managePresets = "Control.managePresets".localized()
        static let replace = "Control.replace".localized()
        static let saveArrange = "Control.saveArrange".localized()
    }

    enum ControlGroup {
        static let camera = "ControlGroup.camera".localized()
        static let composition = "ControlGroup.composition".localized()
        static let effects = "ControlGroup.effects".localized()
        static let presets = "ControlGroup.presets".localized()
        static let interface = "ControlGroup.interface".localized()
    }

    enum Value {
        static let auto = "Value.auto".localized()
        static let on = "Value.on".localized()
        static let off = "Value.off".localized()
        static let custom = "Value.custom".localized()
        static let original = "Value.original".localized()
        static let asShot = "Value.asShot".localized()
        static let tungsten = "Value.tungsten".localized()
        static let fluorescent = "Value.fluorescent".localized()
        static let daylight = "Value.daylight".localized()
        static let cloudy = "Value.cloudy".localized()
        static let shade = "Value.shade".localized()
        static let white = "Value.white".localized()
        static let black = "Value.black".localized()
        static let lensWide = "Value.lensWide".localized()
        static let lensTele = "Value.lensTele".localized()
        static let lensUltraWide = "Value.lensUltraWide".localized()
        static let lensFront = "Value.lensFront".localized()
        static let focusTap = "Value.focusTap".localized()
        static let focusLocked = "Value.focusLocked".localized()
    }

    enum Camera {
        static let takePhoto = "Camera.takePhoto".localized()
        static let focusLock = "Camera.focusLock".localized()
        static let feedbackThanks = "Camera.feedbackThanks".localized()

        static func trialDaysLeft(days: Int) -> String {
            return "Camera.trialDaysLeft".localizedFormat(days)
        }
    }

    enum ControlsList {
        static let title = "ControlsList.title".localized()
        static let add = "ControlsList.add".localized()
        static let remove = "ControlsList.remove".localized()
    }

    enum Library {
        static let title = "Library.title".localized()
        static let close = "Library.close".localized()
        static let edit = "Library.edit".localized()
        static let share = "Library.share".localized()
        static let showAllPhotos = "Library.showAllPhotos".localized()
        static let hideAllPhotos = "Library.hideAllPhotos".localized()
        static let filter = "Library.filter".localized()
        static let filterAll = "Library.filterAll".localized()

        static func photosCount(count: Int) -> String {
            return "Library.photosCount".localizedFormat(count)
        }

        static func controlPhotosCount(count: Int) -> String {
            return "Library.controlPhotosCount".localizedFormat(count)
        }

        static func counter(number: Int, count: Int) -> String {
            return "Library.counter".localizedFormat(number, count)
        }

        static let noDate = "Library.noDate".localized()
        static let today = "Library.today".localized()
        static let yesterday = "Library.yesterday".localized()
        static let photo = "Library.photo".localized()
        static let shotWithControl = "Library.shotWithControl".localized()
        static let shotWithControlInline = "Library.shotWithControlInline".localized()
        static let emptyTitle = "Library.emptyTitle".localized()
        static let emptyControlTitle = "Library.emptyControlTitle".localized()
        static let emptyText = "Library.emptyText".localized()
        static let noAccess = "Library.noAccess".localized()
        static let noAccessTitle = "Library.noAccessTitle".localized()
        static let noAccessText = "Library.noAccessText".localized()
        static let openSettings = "Library.openSettings".localized()
        static let shareFailed = "Library.shareFailed".localized()
        static let deleteFailed = "Library.deleteFailed".localized()
        static let tryAgain = "Library.tryAgain".localized()
        static let savedCopy = "Library.savedCopy".localized()
        static let replaced = "Library.replaced".localized()

        static func exposureSeconds(seconds: String) -> String {
            return "Library.exposureSeconds".localizedFormat(seconds)
        }
    }

    enum Editor {
        static let close = "Editor.close".localized()
        static let undo = "Editor.undo".localized()
        static let redo = "Editor.redo".localized()
        static let saving = "Editor.saving".localized()
        static let original = "Editor.original".localized()
        static let edited = "Editor.edited".localized()
        static let originalHint = "Editor.originalHint".localized()
        static let toggleOriginal = "Editor.toggleOriginal".localized()
        static let holdHint = "Editor.holdHint".localized()
        static let swipeHint = "Editor.swipeHint".localized()
        static let opening = "Editor.opening".localized()

        static func downloading(percent: Int) -> String {
            return "Editor.downloading".localizedFormat(percent)
        }

        static func downloadingShort(percent: Int) -> String {
            return "Editor.downloadingShort".localizedFormat(percent)
        }

        static let openFailed = "Editor.openFailed".localized()
        static let livePhoto = "Editor.livePhoto".localized()
        static let sharedAlbum = "Editor.sharedAlbum".localized()
        static let fromOriginal = "Editor.fromOriginal".localized()
        static let editedInPhotos = "Editor.editedInPhotos".localized()
        static let iPhoneCamera = "Editor.iPhoneCamera".localized()
        static let imported = "Editor.imported".localized()
        static let cropHint = "Editor.cropHint".localized()
        static let crop = "Editor.crop".localized()
        static let cropAccessibilityHint = "Editor.cropAccessibilityHint".localized()
        static let moveLeft = "Editor.moveLeft".localized()
        static let moveRight = "Editor.moveRight".localized()
        static let moveUp = "Editor.moveUp".localized()
        static let moveDown = "Editor.moveDown".localized()
        static let cropDone = "Editor.cropDone".localized()
        static let startTitle = "Editor.startTitle".localized()
        static let startOtherAppText = "Editor.startOtherAppText".localized()
        static let startCurrent = "Editor.startCurrent".localized()
        static let startCurrentText = "Editor.startCurrentText".localized()
        static let startOriginal = "Editor.startOriginal".localized()
        static let startOriginalText = "Editor.startOriginalText".localized()
        static let startShotText = "Editor.startShotText".localized()
        static let startAsShot = "Editor.startAsShot".localized()
        static let startAsShotText = "Editor.startAsShotText".localized()
        static let startClean = "Editor.startClean".localized()
        static let startCleanText = "Editor.startCleanText".localized()
        static let resetTitle = "Editor.resetTitle".localized()
        static let resetText = "Editor.resetText".localized()
        static let discardTitle = "Editor.discardTitle".localized()
        static let discardText = "Editor.discardText".localized()
        static let discard = "Editor.discard".localized()
        static let keepEditing = "Editor.keepEditing".localized()
        static let replace = "Editor.replace".localized()
        static let replaceText = "Editor.replaceText".localized()
        static let replaceLivePhotoText = "Editor.replaceLivePhotoText".localized()
        static let replaceSharedText = "Editor.replaceSharedText".localized()
        static let replaceLockedText = "Editor.replaceLockedText".localized()
        static let copyFormat = "Editor.copyFormat".localized()
        static let saveCopy = "Editor.saveCopy".localized()

        static func saveFormatCopy(format: String) -> String {
            return "Editor.saveFormatCopy".localizedFormat(format)
        }

        static let copyRAWText = "Editor.copyRAWText".localized()
        static let copyHEICText = "Editor.copyHEICText".localized()
        static let copyJPEGText = "Editor.copyJPEGText".localized()
        static let copyText = "Editor.copyText".localized()

        static func copyFormatText(format: String) -> String {
            return "Editor.copyFormatText".localizedFormat(format)
        }

        static let copyLiveText = "Editor.copyLiveText".localized()

        static func copyLiveFormatText(format: String) -> String {
            return "Editor.copyLiveFormatText".localizedFormat(format)
        }

        static let saveFailedTitle = "Editor.saveFailedTitle".localized()
        static let saveFailedText = "Editor.saveFailedText".localized()
        static let tryAgain = "Editor.tryAgain".localized()
        static let backToEditing = "Editor.backToEditing".localized()
    }

    enum Presets {
        static func defaultName(number: Int) -> String {
            return "Presets.defaultName".localizedFormat(number)
        }

        static func settingsCount(count: Int) -> String {
            return "Presets.settingsCount".localizedFormat(count)
        }

        static func savedLooks(count: Int) -> String {
            return "Presets.savedLooks".localizedFormat(count)
        }

        static let noSavedLooks = "Presets.noSavedLooks".localized()
        static let baseSettings = "Presets.baseSettings".localized()
        static let hint = "Presets.hint".localized()
        static let renameHint = "Presets.renameHint".localized()
        static let emptyTitle = "Presets.emptyTitle".localized()
        static let emptyText = "Presets.emptyText".localized()
        static let illustrationValue = "Presets.illustrationValue".localized()
    }

    enum Paywall {
        static let title = "Paywall.title".localized()

        static func subtitle(controls: Int, films: Int) -> String {
            return "Paywall.subtitle".localizedFormat(controls, films)
        }

        static let trialEndedSubtitle = "Paywall.trialEndedSubtitle".localized()

        static func trialActiveSubtitle(days: Int) -> String {
            return "Paywall.trialActiveSubtitle".localizedFormat(days)
        }

        static let filmLooks = "Paywall.filmLooks".localized()
        static let choosePlan = "Paywall.choosePlan".localized()
        static let trial = "Paywall.trial".localized()
        static let monthly = "Paywall.monthly".localized()
        static let yearly = "Paywall.yearly".localized()
        static let lifetime = "Paywall.lifetime".localized()
        static let perMonth = "Paywall.perMonth".localized()

        static func pricePerMonth(price: String) -> String {
            return "Paywall.pricePerMonth".localizedFormat(price)
        }

        static let payOnce = "Paywall.payOnce".localized()
        static let noSubscription = "Paywall.noSubscription".localized()

        static func saving(percent: Int) -> String {
            return "Paywall.saving".localizedFormat(percent)
        }

        static let continueTitle = "Paywall.continueTitle".localized()

        static let startTrial = "Paywall.startTrial".localized()

        static func subscribeMonthly(price: String) -> String {
            return "Paywall.subscribeMonthly".localizedFormat(price)
        }

        static func subscribeYearly(price: String) -> String {
            return "Paywall.subscribeYearly".localizedFormat(price)
        }

        static func unlockMonthly(price: String) -> String {
            return "Paywall.unlockMonthly".localizedFormat(price)
        }

        static func unlockYearly(price: String) -> String {
            return "Paywall.unlockYearly".localizedFormat(price)
        }

        static func buyOnce(price: String) -> String {
            return "Paywall.buyOnce".localizedFormat(price)
        }

        static func legalTrial(monthly: String, yearly: String, lifetime: String) -> String {
            return "Paywall.legalTrial".localizedFormat(monthly, yearly, lifetime)
        }

        static let legalMonthly = "Paywall.legalMonthly".localized()

        static func legalYearly(price: String) -> String {
            return "Paywall.legalYearly".localizedFormat(price)
        }

        static let legalLifetime = "Paywall.legalLifetime".localized()
        static let loading = "Paywall.loading".localized()
        static let purchasing = "Paywall.purchasing".localized()
        static let restoring = "Paywall.restoring".localized()
        static let purchaseFailed = "Paywall.purchaseFailed".localized()
        static let nothingToRestore = "Paywall.nothingToRestore".localized()
        static let plansUnavailable = "Paywall.plansUnavailable".localized()
        static let restore = "Paywall.restore".localized()
        static let restorePurchases = "Paywall.restorePurchases".localized()
        static let redeemCode = "Paywall.redeemCode".localized()
        static let privacyPolicy = "Paywall.privacyPolicy".localized()
        static let termsOfUse = "Paywall.termsOfUse".localized()
        static let allPlans = "Paywall.allPlans".localized()

        static func allPlansLifetime(price: String) -> String {
            return "Paywall.allPlansLifetime".localizedFormat(price)
        }

        static func gateControlTitle(control: String) -> String {
            return "Paywall.gateControlTitle".localizedFormat(control)
        }

        static let gateControlText = "Paywall.gateControlText".localized()
        static let gateFormatText = "Paywall.gateFormatText".localized()
        static let gatePresetTitle = "Paywall.gatePresetTitle".localized()
        static let gatePresetText = "Paywall.gatePresetText".localized()
        static let gateFilmText = "Paywall.gateFilmText".localized()

        static func gateUnlocksMore(controls: Int, films: Int) -> String {
            return "Paywall.gateUnlocksMore".localizedFormat(controls, films)
        }

        static func gateUnlocks(controls: Int, films: Int) -> String {
            return "Paywall.gateUnlocks".localizedFormat(controls, films)
        }
    }

    enum Feedback {
        static let title = "Feedback.title".localized()
        static let subtitle = "Feedback.subtitle".localized()
        static let yes = "Feedback.yes".localized()
        static let no = "Feedback.no".localized()
        static let reasonsTitle = "Feedback.reasonsTitle".localized()
        static let reasonsSubtitle = "Feedback.reasonsSubtitle".localized()
        static let reasonPhotoQuality = "Feedback.reasonPhotoQuality".localized()
        static let reasonControls = "Feedback.reasonControls".localized()
        static let reasonSpeed = "Feedback.reasonSpeed".localized()
        static let reasonMissingFeature = "Feedback.reasonMissingFeature".localized()
        static let reasonPrice = "Feedback.reasonPrice".localized()
        static let reasonOther = "Feedback.reasonOther".localized()
        static let send = "Feedback.send".localized()
    }

    enum Onboarding {
        static func title(app: String) -> String {
            return "Onboarding.title".localizedFormat(app)
        }

        static let description = "Onboarding.description".localized()
        static let hint = "Onboarding.hint".localized()
        static let features = "Onboarding.features".localized()
        static let cameraPermission = "Onboarding.cameraPermission".localized()
        static let galleryPermission = "Onboarding.galleryPermission".localized()
        static let openCamera = "Onboarding.openCamera".localized()
    }

}
