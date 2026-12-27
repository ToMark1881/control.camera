//
//  TextFitTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

/// Opens the screens with the texts of the language the tests run in (`-testLanguage de`) and fails on every text that
/// is cut, breaks inside of a word, leaves its place or covers another one. Run it on the smallest iPhone.
/// The screenshots and `Texts.json`, the place that every text has, are in the attachments
final class TextFitTests: XCTestCase {

    private struct Place: Encodable {
        let screen: String
        let text: String
        let width: Double
        let fontSize: Double
        let lines: Int
        let scale: Double
    }

    private enum Constants {
        /// Fractions of a point are lost when a layout is rounded to pixels
        static let tolerance: CGFloat = 1.0
        /// The board behind the ring of saving is fainter
        static let visibleAlpha: CGFloat = 0.2
        static let animationTime: TimeInterval = 0.6
        /// Smaller than this the text can not be read, whatever the label allows
        static let minimumScale: CGFloat = 0.65
        static let scaleStep: CGFloat = 0.05
        static let price = "R$ 1.299,90"
    }

    private static let actionControls: [ControlType] = [.arrange, .library, .savePreset, .managePresets]

    private var window: UIWindow!
    private var places = [Place]()
    private let presetsStorage = PresetsStorageStub()
    /// The views do not own their outputs
    private var outputs = [AnyObject]()

    override func setUpWithError() throws {
        try super.setUpWithError()

        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first)
        window = UIWindow(windowScene: scene)
        window.windowLevel = .alert
    }

    override func tearDown() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]

        if let data = try? encoder.encode(places) {
            let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
            attachment.name = "Texts.json"
            attachment.lifetime = .keepAlways
            add(attachment)
        }

        window.isHidden = true
        window = nil
        super.tearDown()
    }

    func testOnboarding() throws {
        try check("Onboarding", XCTUnwrap(OnboardingWireframe().createModule(moduleOutput: nil)))
    }

    func testBoard() {
        let titles = ControlType.allCases.filter({ $0 != .empty && !Self.actionControls.contains($0) }).map({ ($0.title, "") })
        let values = Set(ControlType.valueTitles.values).sorted().map({ (ControlType.whiteBalance.title, $0) })

        let editorBarHeight = editorBarHeight()

        // The titles and the values together do not fit into the pages of one board
        for (name, tiles) in [("Board", titles), ("Board values", values)] {
            let texts = tiles.map({ title, value in value.isEmpty ? title.tileTitle.text : value })

            checkBoard(name, BoardViewController(tiles: tiles), texts: texts)
            checkBoard("\(name) editor", BoardViewController(tiles: tiles, barHeight: editorBarHeight), texts: texts)
        }
    }

    /// The tiles of the other kinds: the value has its own label, an action has a smaller frame
    func testOtherTiles() {
        let switchPresenter = SimpleSwitchControlPresenter()
        let switches = [LS.Value.on, LS.Value.off].map { value -> UIViewController in
            let viewController = SimpleSwitchControlViewController()
            viewController.output = switchPresenter
            viewController.loadViewIfNeeded()
            viewController.update(with: SimpleSwitchViewProps(title: ControlType.flash.title, currentValue: value))
            return viewController
        }
        let actionPresenter = ActionSwitchControlPresenter()
        let actionTitles = Self.actionControls.map({ $0.title }) + [LS.Control.saveArrange]
        let actions = actionTitles.map { title -> UIViewController in
            let viewController = ActionSwitchControlViewController()
            viewController.output = actionPresenter
            viewController.loadViewIfNeeded()
            viewController.update(with: ActionSwitchViewProps(title: title, description: ""))
            return viewController
        }

        checkBoard("Board other tiles",
                   BoardViewController(viewControllers: switches + actions),
                   texts: [LS.Value.on, LS.Value.off] + actionTitles.map({ $0.tileTitle.text }))
    }

    func testControlsList() throws {
        var moduleInput: ControlsListModuleInput?
        let viewController = try XCTUnwrap(ControlsListWireframe().createModule(moduleInput: &moduleInput, moduleOutput: nil))
        moduleInput?.setup(with: .contrast, at: 0)

        check("Modules", viewController)
        checkScrolled("Modules", viewController)
    }

    func testManagePresets() throws {
        for name in ["Presets empty", "Presets"] {
            let viewController = try XCTUnwrap(ManagePresetsWireframe().createModule(moduleOutput: nil))
            (viewController.output as? ManagePresetsPresenter)?.presetsStorage = presetsStorage
            check(name, viewController)
            checkScrolled(name, viewController)
            presetsStorage.createPreset(values: [:])
            CameraPreset.films.forEach({ presetsStorage.createPreset(values: $0.values) })
        }
    }

    func testLibrary() {
        let photo = LibraryViewProps(title: DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .none),
                                     subtitle: DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short),
                                     counter: nil,
                                     total: LS.Library.photosCount(count: 12345),
                                     filterTitle: LS.Library.filterAll,
                                     details: LibraryDetailsViewProps(isShotWithControl: true,
                                                                      source: "Portrait 400",
                                                                      details: "\(LS.Value.lensUltraWide) · ISO 1250 · 1/1000 · +0,3 · HEIC",
                                                                      description: ""),
                                     isSharing: false,
                                     isDeleteEnabled: true,
                                     isEditAvailable: true,
                                     message: nil)
        let viewController = LibraryViewController()
        viewController.output = keep(LibraryOutputStub())
        check("Library", viewController) {
            viewController.setup(with: photo)
            viewController.showPhotos(count: 9, selectedIndex: 3, isSelectedRemoved: false)
            viewController.showGrid(with: [LibraryGridSectionViewProps(title: LS.Library.yesterday, count: 9)],
                                    isScrolledToSelected: false)
        }

        viewController.showToast(LS.Library.replaced)
        check("Library toast")

        button(LS.Library.showAllPhotos, in: viewController.view)?.sendActions(for: .touchUpInside)
        check("Library grid")

        for (title, text, button) in [(LS.Library.noAccessTitle, LS.Library.noAccessText, LS.Library.openSettings),
                                      (LS.Library.emptyControlTitle, LS.Library.emptyText, nil)] {
            let viewController = LibraryViewController()
            viewController.output = keep(LibraryOutputStub())
            check("Library \(title)", viewController) {
                viewController.setup(with: LibraryViewProps(title: LS.Library.title,
                                                            subtitle: LS.Library.noAccess,
                                                            counter: LS.Library.counter(number: 1234, count: 12345),
                                                            total: LS.Library.controlPhotosCount(count: 0),
                                                            filterTitle: "Control",
                                                            details: nil,
                                                            isSharing: false,
                                                            isDeleteEnabled: false,
                                                            isEditAvailable: false,
                                                            message: LibraryMessageViewProps(title: title,
                                                                                             text: text,
                                                                                             buttonTitle: button)))
            }
        }
    }

    func testEditor() {
        let viewController = PhotoEditorWireframe().createModule(photoIdentifier: "", moduleOutput: nil)
        (viewController.output as? PhotoEditorPresenter)?.inputService = PhotoEditingInputServiceStub()

        check("Editor", viewController) {
            viewController.setOriginalThumbnail(UIImage(systemName: "photo"))
            viewController.setup(with: self.editorProps(hint: LS.Editor.downloading(percent: 100)))
        }

        for (index, hint) in [LS.Editor.opening, LS.Editor.holdHint, LS.Editor.swipeHint].enumerated() {
            viewController.setup(with: editorProps(hint: hint, subtitle: LS.Editor.downloadingShort(percent: 100)))
            check("Editor hint \(index)")
        }

        viewController.setup(with: editorProps(hint: "", isSaving: true))
        check("Editor saving")

        viewController.setup(with: editorProps(hint: LS.Editor.cropHint, cropAspectRatio: 0.75))
        check("Editor crop")

        viewController.setup(with: editorProps(hint: ""))
        viewController.expandPresetWheel()
        check("Editor presets")
    }

    func testEditorSheets() {
        for isEnabled in [true, false] {
            let saveViewController = SavePhotoViewController()
            let copies = ["RAW", "HEIC", "JPEG"].map({
                SavePhotoCopyViewProps(format: $0,
                                       buttonTitle: LS.Editor.saveFormatCopy(format: $0),
                                       text: LS.Editor.copyJPEGText,
                                       isLocked: false)
            })
            saveViewController.props = SavePhotoViewProps(copies: isEnabled ? copies : [copies[0]],
                                                          replaceText: isEnabled ? LS.Editor.replaceText
                                                                                 : LS.Editor.replaceSharedText,
                                                          isReplaceEnabled: isEnabled)
            check("Save \(isEnabled)", saveViewController)
        }

        check("Discard", DiscardEditsViewController())
        check("Save failure", SaveFailureViewController())

        for (name, props) in [
            ("Start other app", PhotoEditorStartViewProps(title: LS.Editor.startTitle,
                                                          text: LS.Editor.startOtherAppText,
                                                          options: [(LS.Editor.startCurrent, LS.Editor.startCurrentText),
                                                                    (LS.Editor.startOriginal, LS.Editor.startOriginalText)]
                                                              .map(startOption))),
            ("Start shot", PhotoEditorStartViewProps(title: LS.Editor.startTitle,
                                                     text: LS.Editor.startShotText,
                                                     options: [(LS.Editor.startAsShot, LS.Editor.startAsShotText),
                                                               (LS.Editor.startClean, LS.Editor.startCleanText)]
                                                         .map(startOption))),
            ("Reset", PhotoEditorStartViewProps(title: LS.Editor.resetTitle,
                                                text: LS.Editor.resetText,
                                                options: [(LS.Common.reset, nil), (LS.Common.cancel, nil)]
                                                    .map(startOption)))
        ] {
            let viewController = PhotoEditorStartViewController()
            viewController.props = props
            check(name, viewController)
        }
    }

    func testPaywall() {
        let paywallViewController = PaywallViewController()
        paywallViewController.output = keep(PaywallOutputStub())
        check("Paywall", paywallViewController) {
            paywallViewController.update(with: self.paywallProps(purchaseTitle: LS.Paywall.subscribeYearly(price: Constants.price)))
        }
        checkScrolled("Paywall", paywallViewController)

        let trialLegalText = LS.Paywall.legalTrial(monthly: Constants.price, yearly: Constants.price, lifetime: Constants.price)
        let trialViewController = PaywallViewController()
        trialViewController.output = keep(PaywallOutputStub())
        check("Paywall trial", trialViewController) {
            trialViewController.update(with: self.paywallProps(subtitle: LS.Paywall.trialEndedSubtitle,
                                                               purchaseTitle: LS.Paywall.startTrial,
                                                               legalText: trialLegalText,
                                                               hasTrial: true))
        }
        checkScrolled("Paywall trial", trialViewController)

        let activeTrialViewController = PaywallViewController()
        activeTrialViewController.output = keep(PaywallOutputStub())
        check("Paywall during trial", activeTrialViewController) {
            activeTrialViewController.update(with: self.paywallProps(subtitle: LS.Paywall.trialActiveSubtitle(days: 5),
                                                                     purchaseTitle: LS.Paywall.subscribeYearly(price: Constants.price)))
        }
        checkScrolled("Paywall during trial", activeTrialViewController)

        let gates = [
            PaywallGateViewProperties(tileTitle: ControlType.bloomLevel.title,
                                      title: LS.Paywall.gateControlTitle(control: ControlType.bloomLevel.title),
                                      description: LS.Paywall.gateControlText,
                                      unlocksText: LS.Paywall.gateUnlocksMore(controls: 13, films: 6),
                                      allPlansTitle: LS.Paywall.allPlansLifetime(price: Constants.price)),
            PaywallGateViewProperties(tileTitle: ControlType.selectPreset.title,
                                      title: LS.Paywall.gatePresetTitle,
                                      description: LS.Paywall.gatePresetText,
                                      unlocksText: LS.Paywall.gateUnlocks(controls: 14, films: 6),
                                      allPlansTitle: LS.Paywall.allPlans)
        ]

        for (index, gate) in gates.enumerated() {
            let gateViewController = PaywallGateViewController()
            gateViewController.output = keep(PaywallOutputStub())
            check("Gate \(index)", gateViewController) {
                gateViewController.update(with: self.paywallProps(purchaseTitle: LS.Paywall.unlockYearly(price: Constants.price),
                                                                  gate: gate))
            }

            let trialGateViewController = PaywallGateViewController()
            trialGateViewController.output = keep(PaywallOutputStub())
            check("Gate trial \(index)", trialGateViewController) {
                trialGateViewController.update(with: self.paywallProps(purchaseTitle: LS.Paywall.startTrial,
                                                                       legalText: trialLegalText,
                                                                       gate: gate))
            }
        }
    }

    func testFeedback() {
        let reasons = FeedbackReason.allCases.map({ FeedbackReasonViewProps(title: $0.title, isSelected: false) })

        for props in [FeedbackViewProps(title: LS.Feedback.title,
                                        subtitle: LS.Feedback.subtitle,
                                        reasons: nil,
                                        isSendEnabled: false),
                      FeedbackViewProps(title: LS.Feedback.reasonsTitle,
                                        subtitle: LS.Feedback.reasonsSubtitle,
                                        reasons: reasons,
                                        isSendEnabled: true)] {
            let viewController = FeedbackViewController()
            viewController.output = keep(FeedbackOutputStub())
            check("Feedback \(props.reasons == nil ? 1 : 2)", viewController) {
                viewController.setup(with: props)
            }
        }
    }

}

// MARK: - Contents of the screens
private extension TextFitTests {

    func keep<Output: AnyObject>(_ output: Output) -> Output {
        outputs.append(output)

        return output
    }

    func startOption(title: String, text: String?) -> PhotoEditorStartOptionViewProps {
        return PhotoEditorStartOptionViewProps(title: title, text: text, isHighlighted: false)
    }

    func editorProps(hint: String,
                     subtitle: String = LS.Editor.iPhoneCamera,
                     cropAspectRatio: CGFloat? = nil,
                     isSaving: Bool = false) -> PhotoEditorViewProps {
        let settings = [ControlType.exposureValue, .whiteBalance, .contrast].map({
            ShootSettingViewProps(type: $0, title: $0.title, value: LS.Value.asShot, isDefault: false)
        })
        let presetWheel = PresetWheelViewProps(title: ControlType.selectPreset.title,
                                               names: [LS.Value.off] + CameraPreset.films.map({ $0.name }),
                                               selectedIndex: 0,
                                               lockedIndexes: [1, 2])

        return PhotoEditorViewProps(title: LS.Editor.livePhoto,
                                    subtitle: subtitle,
                                    settings: settings,
                                    presetWheel: presetWheel,
                                    cropAspectRatio: cropAspectRatio,
                                    isOriginalEnabled: true,
                                    hint: PhotoEditorHintViewProps(text: hint, isHighlighted: false),
                                    isComparing: false,
                                    isUndoEnabled: true,
                                    isRedoEnabled: true,
                                    isSaveEnabled: true,
                                    isSaving: isSaving,
                                    isCloseEnabled: true)
    }

    func paywallProps(subtitle: String = LS.Paywall.subtitle(controls: 14, films: 6),
                      purchaseTitle: String,
                      legalText: String = LS.Paywall.legalYearly(price: Constants.price),
                      gate: PaywallGateViewProperties? = nil,
                      hasTrial: Bool = false) -> PaywallViewProperties {
        let trial = PaywallPlanViewProperties(title: LS.Paywall.trial,
                                              price: Constants.price,
                                              period: LS.Paywall.noSubscription,
                                              badge: nil,
                                              isSelected: true,
                                              isWide: true)
        let plans = (hasTrial ? [trial] : []) + [
            PaywallPlanViewProperties(title: LS.Paywall.monthly,
                                      price: Constants.price,
                                      period: LS.Paywall.perMonth,
                                      badge: nil,
                                      isSelected: false),
            PaywallPlanViewProperties(title: LS.Paywall.yearly,
                                      price: Constants.price,
                                      period: LS.Paywall.pricePerMonth(price: Constants.price),
                                      badge: LS.Paywall.saving(percent: 50),
                                      isSelected: true),
            PaywallPlanViewProperties(title: LS.Paywall.lifetime,
                                      price: Constants.price,
                                      period: LS.Paywall.payOnce,
                                      badge: nil,
                                      isSelected: false)
        ]

        return PaywallViewProperties(gate: gate,
                                     subtitle: subtitle,
                                     proFeatureTitles: ControlType.proControlTypes.map({ $0.title }) + [LS.Paywall.filmLooks],
                                     plans: plans,
                                     purchaseTitle: purchaseTitle,
                                     legalText: legalText,
                                     statusMessage: nil,
                                     isInteractionEnabled: true)
    }

}

// MARK: - Check
private extension TextFitTests {

    func check(_ name: String, _ viewController: UIViewController, setup: () -> Void = {}) {
        window.rootViewController = viewController
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        setup()
        check(name)
        checkSheetHeight(name, viewController)
    }

    /// The place above the board of the editor: on a low screen its tiles are smaller than the ones of the camera
    func editorBarHeight() -> CGFloat {
        let viewController = PhotoEditorWireframe().createModule(photoIdentifier: "", moduleOutput: nil)
        (viewController.output as? PhotoEditorPresenter)?.inputService = PhotoEditingInputServiceStub()
        window.rootViewController = viewController
        window.makeKeyAndVisible()
        window.layoutIfNeeded()

        let boardView = views(of: ControlBoardView.self, in: viewController.view).first
        XCTAssertNotNil(boardView)

        return (boardView?.frame.minY ?? 0.0) - viewController.view.safeAreaInsets.top
    }

    /// The first page has no tiles
    func checkBoard(_ name: String, _ boardViewController: BoardViewController, texts: [String]) {
        check(name, boardViewController)

        let pagerView = boardViewController.boardView.pagerView

        for page in 1..<Int((pagerView.contentSize.width / pagerView.bounds.width).rounded(.up)) {
            pagerView.contentOffset.x = CGFloat(page) * pagerView.bounds.width
            check("\(name) \(page)")
        }

        let shownTexts = Set(places.filter({ $0.screen.hasPrefix(name) }).map({ $0.text }))
        texts.forEach({ XCTAssertTrue(shownTexts.contains($0), "\($0) is not on the board") })
    }

    /// Checks what is on the screen now
    func check(_ name: String) {
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(Constants.animationTime))
        attachScreenshot(name)

        let labels = visibleLabels(in: window)
        labels.forEach({ check($0, screen: name) })

        // The rows of a table go under its headers
        let stillLabels = labels.filter({ !isInTableHeader($0) })

        for (index, label) in stillLabels.enumerated() {
            for otherLabel in stillLabels[(index + 1)...] {
                let overlap = visibleFrame(of: label).intersection(visibleFrame(of: otherLabel))

                if !overlap.isNull, min(overlap.width, overlap.height) > Constants.tolerance {
                    XCTFail("\(name): “\(label.text ?? "")” covers “\(otherLabel.text ?? "")”")
                }
            }
        }
    }

    func checkScrolled(_ name: String, _ viewController: UIViewController) {
        guard let scrollView = views(of: UIScrollView.self, in: viewController.view)
            .first(where: { $0.contentSize.height > $0.bounds.height }) else { return }

        scrollView.contentOffset.y = scrollView.contentSize.height - scrollView.bounds.height + scrollView.adjustedContentInset.bottom
        check("\(name) scrolled")
    }

    func checkSheetHeight(_ name: String, _ viewController: UIViewController) {
        guard let height = (viewController as? PhotoEditorSheetViewController)?.preferredSheetHeight else { return }

        // The other sheets scroll
        XCTAssertLessThanOrEqual(height, viewController.view.safeAreaLayoutGuide.layoutFrame.height, "\(name) is too tall")
    }

    func check(_ label: UILabel, screen: String) {
        guard let text = label.text else { return }

        let scale = fittingScale(of: label)
        places.append(Place(screen: screen,
                            text: text,
                            width: label.bounds.width,
                            fontSize: label.font.pointSize,
                            lines: label.numberOfLines,
                            scale: scale ?? 0.0))

        // One line in a label with the height of two has to stand on its bottom, like the titles of the neighbours
        if screen.hasPrefix("Board") {
            let isLow = topOfInk(in: label) >= 0.45 * label.bounds.height
            let isOneLine = label.textRect(forBounds: label.bounds, limitedToNumberOfLines: 0).height < 0.7 * label.bounds.height

            if text.contains("\n") ? isLow : isOneLine && !isLow {
                XCTFail("\(screen): “\(text)” is not in its place in \(label.bounds.size)")
            }
        }

        if scale == nil {
            XCTFail("\(screen): “\(text)” does not fit \(label.bounds.size), lines: \(label.numberOfLines)")
        }

        let frame = textFrame(of: label)
        var superview = label.superview

        while let view = superview, !(view is UIScrollView) {
            let bounds = view.convert(view.bounds, to: window)

            if frame.minX < bounds.minX - Constants.tolerance || frame.maxX > bounds.maxX + Constants.tolerance {
                XCTFail("\(screen): “\(text)” is wider than its place in \(type(of: view)): \(frame) \(bounds)")
                break
            }

            superview = view.superview
        }

        checkRoundButton(label, frame: frame, screen: screen)
    }

    /// The corners of the text have to be inside of the ring
    func checkRoundButton(_ label: UILabel, frame: CGRect, screen: String) {
        guard let button = label.superview as? UIButton,
              button.bounds.width == button.bounds.height,
              button.layer.cornerRadius >= button.bounds.width / 2.0 else { return }

        let radius = button.bounds.width / 2.0 - button.layer.borderWidth
        // The capital letters are lower than the line
        let distance = hypot(frame.width / 2.0, label.font.capHeight / 2.0)

        XCTAssertLessThanOrEqual(distance, radius, "\(screen): “\(label.text ?? "")” is over the ring")
    }

    /// The distance from the top of the label to the first drawn pixel
    func topOfInk(in label: UILabel) -> CGFloat {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let image = UIGraphicsImageRenderer(bounds: label.bounds, format: format).image { label.layer.render(in: $0.cgContext) }
        guard let cgImage = image.cgImage else { return 0.0 }

        var alphas = [UInt8](repeating: 0, count: cgImage.width * cgImage.height)
        CGContext(data: &alphas, width: cgImage.width, height: cgImage.height, bitsPerComponent: 8, bytesPerRow: cgImage.width,
                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)?
            .draw(cgImage, in: CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height))

        return CGFloat((alphas.firstIndex(where: { $0 > 64 }) ?? 0) / cgImage.width)
    }

    /// The scale of the font the label takes to show the whole text, nil when the text is cut or breaks inside of a word
    func fittingScale(of label: UILabel) -> CGFloat? {
        let minimumScale = label.adjustsFontSizeToFitWidth
            ? max(label.minimumScaleFactor, Constants.minimumScale)
            : 1.0
        return stride(from: 1.0, through: minimumScale - 0.001, by: -Constants.scaleStep).first(where: { scale in
            let size = textSize(of: label, scale: scale, lines: label.numberOfLines)
            let wholeSize = textSize(of: label, scale: scale, lines: label.numberOfLines == 1 ? 1 : 0)

            return size == wholeSize
                && size.width <= label.bounds.width + Constants.tolerance
                && size.height <= label.bounds.height + Constants.tolerance
                // A label takes a smaller font until the longest word is whole
                && wordWidth(of: label, scale: scale) <= label.bounds.width + Constants.tolerance
        })
    }

    /// Measured by a label: its lines are higher than the ones of a string
    func textSize(of label: UILabel, scale: CGFloat, lines: Int) -> CGSize {
        let probeLabel = UILabel()
        probeLabel.font = label.font.withSize(label.font.pointSize * scale)
        probeLabel.text = label.text
        if let mixedText = mixedText(of: label) {
            probeLabel.attributedText = mixedText
        }
        probeLabel.numberOfLines = lines

        let width = lines == 1 ? CGFloat.greatestFiniteMagnitude : label.bounds.width + Constants.tolerance

        return probeLabel.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    func wordWidth(of label: UILabel, scale: CGFloat) -> CGFloat {
        let font = label.font.withSize(label.font.pointSize * scale) as Any
        let text = label.text ?? ""
        var width: CGFloat = 0.0

        let mixedText = mixedText(of: label)

        text.enumerateSubstrings(in: text.startIndex..., options: .byWords) { word, range, _, _ in
            let wordWidth = mixedText?.attributedSubstring(from: NSRange(range, in: text)).size().width
                ?? ((word ?? "") as NSString).size(withAttributes: [.font: font]).width
            width = max(width, wordWidth)
        }

        return width
    }

    /// The text of a label with several fonts: `label.font` is only the first of them
    func mixedText(of label: UILabel) -> NSAttributedString? {
        guard let text = label.attributedText else { return nil }

        var fonts = Set<UIFont>()
        text.enumerateAttribute(.font, in: NSRange(location: 0, length: text.length)) { font, _, _ in
            (font as? UIFont).map({ _ = fonts.insert($0) })
        }

        return fonts.count > 1 ? text : nil
    }

    func textFrame(of label: UILabel) -> CGRect {
        var rect = label.textRect(forBounds: label.bounds, limitedToNumberOfLines: label.numberOfLines)
        // It is drawn in the middle
        rect.origin.y = label.bounds.midY - rect.height / 2.0

        return label.convert(rect, to: window)
    }

    /// Without the part that a list hides
    func visibleFrame(of label: UILabel) -> CGRect {
        var frame = textFrame(of: label)
        var superview = label.superview

        while let view = superview {
            if view.clipsToBounds {
                frame = frame.intersection(view.convert(view.bounds, to: window))
            }

            superview = view.superview
        }

        return frame
    }

    func isInTableHeader(_ view: UIView) -> Bool {
        return view is UITableViewHeaderFooterView || view.superview.map(isInTableHeader) == true
    }

    func visibleLabels(in view: UIView, alpha: CGFloat = 1.0) -> [UILabel] {
        let alpha = alpha * view.alpha

        guard !view.isHidden, alpha > Constants.visibleAlpha else { return [] }

        if let label = view as? UILabel {
            let isOnScreen = window.bounds.intersects(label.convert(label.bounds, to: window))

            return label.text?.isEmpty == false && isOnScreen ? [label] : []
        }

        return view.subviews.flatMap({ visibleLabels(in: $0, alpha: alpha) })
    }

    func views<View: UIView>(of type: View.Type, in view: UIView) -> [View] {
        return [view as? View].compactMap({ $0 }) + view.subviews.flatMap({ views(of: type, in: $0) })
    }

    func button(_ label: String, in view: UIView) -> UIButton? {
        return views(of: UIButton.self, in: view).first(where: { $0.accessibilityLabel == label })
    }

    func attachScreenshot(_ name: String) {
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

}

// MARK: - Stubs

/// The board of the camera, which is not built in the simulator
private final class BoardViewController: UIViewController {

    private enum Constants {
        /// The camera is in a navigation controller, its bar makes the tiles smaller
        static let navigationBarHeight: CGFloat = 54.0
    }

    let boardView = ControlBoardView(firstPageView: UIView())

    private static let presenter = ArraySwitchControlPresenter()

    private let tiles: [UIViewController]

    init(viewControllers: [UIViewController], barHeight: CGFloat = Constants.navigationBarHeight) {
        tiles = viewControllers
        super.init(nibName: nil, bundle: nil)
        additionalSafeAreaInsets.top = barHeight
    }

    convenience init(tiles: [(title: String, value: String)], barHeight: CGFloat = Constants.navigationBarHeight) {
        self.init(viewControllers: tiles.map { title, value in
            let viewController = ArraySwitchControlViewController()
            viewController.output = Self.presenter
            viewController.loadViewIfNeeded()
            viewController.update(with: ArraySwitchViewProps(title: title,
                                                             array: [value],
                                                             selectedIndex: 0,
                                                             elementHeight: nil,
                                                             isPanDirectionInverted: false))
            return viewController
        }, barHeight: barHeight)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.addSubview(boardView)
        view.backgroundColor = .black
        boardView.ezl.edgesToSuperview(usingSafeArea: true)
        boardView.setup(with: [CollectionSectionModel(with: tiles.map { viewController in
            addChild(viewController)
            viewController.didMove(toParent: self)

            return ControlContainerCellViewModel(embeddedView: viewController.view)
        })])
    }

}

private final class LibraryOutputStub: LibraryViewOutput {
    func onViewDidLoad() {}
    func onSelectPhoto(at index: Int) {}
    func requestImage(at index: Int, pixelSize: CGSize, completion: @escaping (UIImage) -> Void) -> (() -> Void) {
        return {}
    }
    func photoDescription(at index: Int) -> String? { return nil }
    func photoMarks(at index: Int) -> LibraryPhotoMarks { return LibraryPhotoMarks(isShotWithControl: true, isRAW: true) }
    func onFilterButtonTap() {}
    func onShareButtonTap(_ button: UIView) {}
    func onDeleteButtonTap() {}
    func onEditButtonTap() {}
    func onMessageButtonTap() {}
    func onClosed() {}
}

private final class PaywallOutputStub: PaywallViewOutput {
    func onViewDidLoad() {}
    func didSelectPlan(at index: Int) {}
    func onPurchaseTap() {}
    func onCloseTap() {}
    func onRedeemCodeTap() {}
    func onAllPlansTap() {}
    func onRestoreTap() {}
    func onPrivacyPolicyTap() {}
    func onTermsOfUseTap() {}
}

private final class FeedbackOutputStub: FeedbackViewOutput {
    func onViewDidLoad() {}
    func onYesTap() {}
    func onNoTap() {}
    func onReasonTap(at index: Int) {}
    func onSendTap() {}
    func onCloseTap() {}
    func onDismissed() {}
}

/// The photo never opens
private final class PhotoEditingInputServiceStub: PhotoEditingInputService {
    func requestImage(ofPhotoWith identifier: String, pixelSize: CGSize, completion: @escaping (UIImage) -> Void) {}
    func canEditReducedCopy(ofPhotoWith identifier: String) -> Bool { return false }
    func loadInput(ofPhotoWith identifier: String,
                   fromOriginal: Bool,
                   progress: @escaping (Double) -> Void,
                   completion: @escaping (Result<PhotoEditingInput, Error>) -> Void) -> (() -> Void) {
        return {}
    }
}
