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

    weak var moduleOutput: ControlsListModuleOutput?

    var selectedControl: ControlType!
    var selectedIndex: Int!

    /// The PRO control the user tried to add: it is applied
    /// right after a successful unlock
    private var pendingProControl: ControlType?

}

// MARK: - Module Input
extension ControlsListPresenter: ControlsListModuleInput {
    
    func setup(with selectedControl: ControlType, at index: Int) {
        self.selectedControl = selectedControl
        self.selectedIndex = index
    }
    
}

// MARK: - View - Presenter
extension ControlsListPresenter: ControlsListViewOutput {
    
    func onViewDidLoad() {
        reloadUI()
    }
    
    func onRemoveControlTap() {
        update(control: .empty)
    }
    
    func didSelect(model: TableCellViewModel) {
        guard let model = model as? ControlCellViewModel else {
            return
        }

        let updatedControl = model.type

        // Adding a PRO control requires the subscription
        guard !updatedControl.isProControl || proSubscriptionService.isProUnlocked else {
            pendingProControl = updatedControl
            router.presentPaywall(gate: .control(updatedControl), moduleOutput: self)
            return
        }

        update(control: updatedControl)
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
            .filter({ !$0.isDockControl })
            .filter({ !$0.isRecipeControl || FeatureFlags.isNewPipelineEnabled })
            .sorted(by: { $0.title < $1.title })
        
        let sections = builder.buildSections(for: controls,
                                             selectedControl: selectedControl,
                                             shouldIgnoreEmptyControl: true,
                                             isProUnlocked: proSubscriptionService.isProUnlocked)
        
        let shouldShowRemoveButton = selectedControl != .empty
        let properties: ControlsListViewProperties = .init(sections: sections,
                                                           shouldShowRemoveButton: shouldShowRemoveButton)
        view.update(with: properties)
    }
    
    func update(control: ControlType) {
        arrangeService.update(control: control, at: selectedIndex)
        moduleOutput?.didUpdate(control: control)
        
        selectedControl = control
        reloadUI()
        
        view.dismiss(animated: true)
    }
    
}
