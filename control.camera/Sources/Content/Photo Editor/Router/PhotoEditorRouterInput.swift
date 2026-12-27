//  VIPER Template created by Vladyslav Vdovychenko
//
//  PhotoEditorRouterInput.swift
//  control.camera
//

import Foundation

protocol PhotoEditorRouterInput: AnyObject {
    func presentDiscardSheet(onDiscard: @escaping () -> Void)
    /// - Parameter onCopy: called with the index of the chosen copy
    /// - Parameter onLockedCopy: the user wants a copy that needs PRO
    func presentSaveSheet(with props: SavePhotoViewProps,
                          onCopy: @escaping (Int) -> Void,
                          onLockedCopy: @escaping () -> Void,
                          onReplace: @escaping () -> Void)
    func presentSaveFailureSheet(onRetry: @escaping () -> Void)
    /// - Parameter onSelect: called with the index of the chosen option
    func presentStartSheet(with props: PhotoEditorStartViewProps, onSelect: @escaping (Int) -> Void)
    func presentControlsList(moduleInput: inout ControlsListModuleInput?,
                             moduleOutput: ControlsListModuleOutput,
                             arrangeService: ControlArrangeService,
                             excludedControls: [ControlType])
    func presentManagePresets(moduleOutput: ManagePresetsModuleOutput)
    func presentPaywall(gate: PaywallGate, moduleOutput: PaywallModuleOutput)
    func dismiss()
}
