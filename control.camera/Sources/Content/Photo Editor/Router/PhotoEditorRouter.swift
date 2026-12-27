//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorRouter.swift
//  control.camera
//

import UIKit

final class PhotoEditorRouter: BaseRouter {

    // MARK: - Injected

    weak var output: PhotoEditorRouterOutput!
    weak var view: BaseViewControllerProtocol!

    // MARK: - Private

    private enum Constants {
        static let sheetCornerRadius: CGFloat = 20.0
    }

    private lazy var controlsListWireframe = { ControlsListWireframe() }()
    private lazy var managePresetsWireframe = { ManagePresetsWireframe() }()
    private lazy var paywallWireframe = { PaywallWireframe() }()

}

// MARK: - PhotoEditorRouterInput
extension PhotoEditorRouter: PhotoEditorRouterInput {

    func presentDiscardSheet(onDiscard: @escaping () -> Void) {
        let viewController = DiscardEditsViewController()
        viewController.onDiscard = onDiscard
        presentSheet(viewController)
    }

    func presentSaveSheet(with props: SavePhotoViewProps,
                          onCopy: @escaping (Int) -> Void,
                          onLockedCopy: @escaping () -> Void,
                          onReplace: @escaping () -> Void) {
        let viewController = SavePhotoViewController()
        viewController.props = props
        viewController.onCopy = onCopy
        viewController.onLockedCopy = onLockedCopy
        viewController.onReplace = onReplace
        presentSheet(viewController)
    }

    func presentSaveFailureSheet(onRetry: @escaping () -> Void) {
        let viewController = SaveFailureViewController()
        viewController.onRetry = onRetry
        presentSheet(viewController)
    }

    func presentStartSheet(with props: PhotoEditorStartViewProps, onSelect: @escaping (Int) -> Void) {
        let viewController = PhotoEditorStartViewController()
        viewController.props = props
        viewController.onSelect = onSelect
        presentSheet(viewController)
    }

    func presentControlsList(moduleInput: inout ControlsListModuleInput?,
                             moduleOutput: ControlsListModuleOutput,
                             arrangeService: ControlArrangeService,
                             excludedControls: [ControlType]) {
        controlsListWireframe.presentIn(view,
                                        moduleInput: &moduleInput,
                                        moduleOutput: moduleOutput,
                                        arrangeService: arrangeService,
                                        excludedControls: excludedControls)
    }

    func presentManagePresets(moduleOutput: ManagePresetsModuleOutput) {
        managePresetsWireframe.presentIn(view, moduleOutput: moduleOutput)
    }

    func presentPaywall(gate: PaywallGate, moduleOutput: PaywallModuleOutput) {
        guard !paywallWireframe.isShowed else { return }

        paywallWireframe.presentGateIn(view, gate: gate, moduleOutput: moduleOutput)
    }

    func dismiss() {
        view.dismiss(animated: true)
    }

}

// MARK: - Private
private extension PhotoEditorRouter {

    func presentSheet(_ viewController: PhotoEditorSheetViewController) {
        viewController.modalPresentationStyle = .pageSheet

        if let sheet = viewController.sheetPresentationController {
            sheet.preferredCornerRadius = Constants.sheetCornerRadius

            if #available(iOS 16.0, *) {
                sheet.detents = [.custom { [weak viewController] _ in
                    viewController?.preferredSheetHeight
                }]
            } else {
                sheet.detents = [.medium()]
            }
        }

        view.present(viewController, animated: true)
    }

}
