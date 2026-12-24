//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ControlsListPresenter.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import Foundation

final class ControlsListPresenter: BasePresenter {
    
    weak var view: ControlsListViewInput!
    var router: ControlsListRouterInput!
    var builder: ControlsListViewModelBuilder!
    var arrangeService: ControlArrangeService!
    var proSubscriptionService: ProSubscriptionService!
    /// The board of the photo editor has no controls of shooting
    var excludedControls = [ControlType]()

    weak var moduleOutput: ControlsListModuleOutput?

    var selectedControl: ControlType!
    var selectedIndex: Int!

    /// The selected control is only offered for the empty slot
    /// at `selectedIndex` and is not on the board yet
    private var isAddingControl = false

    /// The PRO control the user tried to add: it is applied
    /// right after a successful unlock
    private var pendingProControl: ControlType?

}

// MARK: - Module Input
extension ControlsListPresenter: ControlsListModuleInput {
    
    func setup(with selectedControl: ControlType, at index: Int) {
        self.selectedControl = selectedControl
        self.selectedIndex = index
        self.isAddingControl = selectedControl != .empty
            && arrangeService.controlArrangement[safe: index] == .empty
    }
    
}

// MARK: - View - Presenter
extension ControlsListPresenter: ControlsListViewOutput {
    
    func onViewDidLoad() {
        reloadUI()
    }
    
    func onActionButtonTap() {
        if isAddingControl {
            add(control: selectedControl)
        } else {
            update(control: .empty)
        }
    }
    
    func didSelect(model: TableCellViewModel) {
        guard let model = model as? ControlCellViewModel else {
            return
        }

        add(control: model.type)
    }
    
}

// MARK: - Router - Presenter
extension ControlsListPresenter: ControlsListRouterOutput {

}

// MARK: - Paywall
extension ControlsListPresenter: PaywallModuleOutput {

    func didUnlockPro() {
        if let pendingControl = pendingProControl {
            update(control: pendingControl)
        }

        pendingProControl = nil
        reloadUI()
    }

}

private extension ControlsListPresenter {
    
    func reloadUI() {
        // Dock controls are pinned to their own row
        // and can not be placed into the grid
        let controls = ControlType.allCases
            .filter({ !$0.isDockControl && !excludedControls.contains($0) })
            .filter({ !$0.isRecipeControl || FeatureFlags.isNewPipelineEnabled })
            .sorted(by: { $0.title.localizedStandardCompare($1.title) == .orderedAscending })
        
        let sections = builder.buildSections(for: controls,
                                             selectedControl: selectedControl,
                                             shouldIgnoreEmptyControl: true,
                                             isProUnlocked: proSubscriptionService.isProUnlocked)
        
        let properties: ControlsListViewProperties = .init(sections: sections,
                                                           actionButtonTitle: actionButtonTitle)
        view.update(with: properties)
    }

    var actionButtonTitle: String? {
        guard selectedControl != .empty else {
            return nil
        }

        return isAddingControl ? LS.ControlsList.add : LS.ControlsList.remove
    }

    func add(control: ControlType) {
        // Adding a PRO control requires the subscription
        guard !control.isProControl || proSubscriptionService.isProUnlocked else {
            pendingProControl = control
            router.presentPaywall(gate: .control(control), moduleOutput: self)
            return
        }

        update(control: control)
    }
    
    func update(control: ControlType) {
        arrangeService.update(control: control, at: selectedIndex)
        moduleOutput?.didUpdate(control: control)
        
        selectedControl = control
        reloadUI()
        
        view.dismiss(animated: true)
    }
    
}
