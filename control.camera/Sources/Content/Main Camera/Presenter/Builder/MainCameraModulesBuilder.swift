//
//  MainCameraModulesBuilder.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 17.03.2024.
//

import EZLayout
import UIKit

protocol MainCameraModulesBuilder {
    /// Applies to the controls that are already built as well
    var isProBadgeHidden: Bool { get set }

    func buildSections(for orderedControls: [ControlType]) -> [CollectionSectionModel]
}

class MainCameraModulesBuilderImplementation: MainCameraModulesBuilder {
    
    weak var parent: (MainCameraParentDisplayable & SwitchControlModuleOutput)!
    var router: MainCameraRouterInputProtocol!

    var isProBadgeHidden = false {
        didSet {
            proBadgeViews.allObjects.forEach({ $0.isHidden = isProBadgeHidden })
        }
    }

    /// The badges are owned by the control views
    private let proBadgeViews = NSHashTable<UIView>.weakObjects()
    
    func buildSections(for orderedControls: [ControlType]) -> [CollectionSectionModel] {
        var sections = [CollectionSectionModel]()
        var viewModels = [CollectionCellViewModel]()
        
        for index in orderedControls.indices {
            let controlType = orderedControls[index]
            var viewModel: CollectionCellViewModel
            
            switch controlType {
            case .flash:
                viewModel = buildFlashViewModel(for: index)
            case .form:
                viewModel = buildFormViewModel(for: index)
            case .device:
                viewModel = buildDeviceViewModel(for: index)
            case .zoom:
                viewModel = buildZoomViewModel(for: index)
            case .ui:
                viewModel = buildUIViewModel(for: index)
            case .library:
                viewModel = buildLibraryViewModel(for: index)
            case .focus:
                viewModel = buildFocusViewModel(for: index)
            case .exposure:
                viewModel = buildExposureViewModel(for: index)
            case .iso:
                viewModel = buildISOViewModel(for: index)
            case .whiteBalance:
                viewModel = buildWhiteBalanceViewModel(for: index)
            case .whiteBalancePreset:
                viewModel = buildWhiteBalancePresetViewModel(for: index)
            case .shutter:
                viewModel = buildShutterButtonViewModel(for: index)
            case .arrange:
                viewModel = buildArrangeViewModel(for: index)
            case .format:
                viewModel = buildFormatViewModel(for: index)
            case .frame:
                viewModel = buildFrameViewModel(for: index)
            case .borderColor:
                viewModel = buildBorderColorViewModel(for: index)
            case .noise:
                viewModel = buildNoiseViewModel(for: index)
            case .contrast:
                viewModel = buildColorCorrectionViewModel(for: index, moduleInput: &parent.contrastModuleInput)
            case .red:
                viewModel = buildColorCorrectionViewModel(for: index, moduleInput: &parent.redModuleInput)
            case .green:
                viewModel = buildColorCorrectionViewModel(for: index, moduleInput: &parent.greenModuleInput)
            case .blue:
                viewModel = buildColorCorrectionViewModel(for: index, moduleInput: &parent.blueModuleInput)
            case .blackWhite:
                viewModel = buildBlackWhiteViewModel(for: index)
            case .exposureValue, .gamma, .shoulder, .lift, .highlights, .shadows, .chrome,
                 .look, .bloomLevel, .bloom, .halation, .grainSize:
                viewModel = buildRecipeViewModel(for: index, type: controlType)
            case .savePreset:
                viewModel = buildSavePresetViewModel(for: index)
            case .selectPreset:
                viewModel = buildSelectPresetViewModel(for: index)
            case .managePresets:
                viewModel = buildManagePresetsViewModel(for: index)
            case .empty:
                viewModel = buildEmptyViewModel(for: index)
            }
            
            if controlType.isProControl, let containerViewModel = viewModel as? ControlContainerCellViewModel {
                addProBadge(to: containerViewModel.embeddedView)
            }

            viewModels.append(viewModel)
        }
        
        let section = CollectionSectionModel(with: viewModels)
        sections.append(section)
        
        return sections
    }
    
}

private extension MainCameraModulesBuilderImplementation {

    enum Constants {
        static let proBadgeText = "PRO"
        static let proBadgeFontSize: CGFloat = 8.0
        static let proBadgeInset: CGFloat = 6.0
    }

    /// The control view has to stay the first subview: the highlight looks for it there
    func addProBadge(to embeddedView: UIView) {
        // The grey frame is the first image of every control. It is a square
        // inside of a wider cell, so the badge goes to its corner. The bottom
        // one: a long title takes the top on small screens
        guard let frameView = embeddedView.subviews.first?.subviews.lazy
            .compactMap({ $0 as? UIImageView }).first else {
            return
        }

        let badgeView = PaywallBadgeView(text: Constants.proBadgeText,
                                         style: .tinted,
                                         fontSize: Constants.proBadgeFontSize)
        badgeView.isHidden = isProBadgeHidden

        embeddedView.addSubview(badgeView)
        badgeView.ezl.bottom(to: frameView, offset: -Constants.proBadgeInset)
        badgeView.ezl.trailing(to: frameView, offset: -Constants.proBadgeInset)

        proBadgeViews.add(badgeView)
    }
    
    func buildFlashViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupLightControl(for: embeddingView,
                                 moduleInput: &parent.lightModuleInput,
                                 moduleOutput: parent)
        parent.lightModuleInput?.setControl(index: index)
        
        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildFormViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupFormControl(for: embeddingView,
                                moduleInput: &parent.formModuleInput,
                                moduleOutput: parent)
        parent.formModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildDeviceViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupDeviceControl(for: embeddingView,
                                  moduleInput: &parent.deviceModuleInput,
                                  moduleOutput: parent)
        parent.deviceModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildZoomViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupZoomControl(for: embeddingView,
                                moduleInput: &parent.zoomModuleInput,
                                moduleOutput: parent)
        parent.zoomModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildUIViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupUIControl(for: embeddingView,
                              moduleInput: &parent.uiModuleInput,
                              moduleOutput: parent)
        parent.uiModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildLibraryViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupLibraryControl(for: embeddingView,
                                   moduleInput: &parent.libraryModuleInput,
                                   moduleOutput: parent)
        parent.libraryModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildFocusViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupFocusControl(for: embeddingView,
                                 moduleInput: &parent.focusModuleInput,
                                 moduleOutput: parent)
        parent.focusModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildExposureViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupExposureControl(for: embeddingView,
                                    moduleInput: &parent.exposureModuleInput,
                                    moduleOutput: parent)
        parent.exposureModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildISOViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupISOControl(for: embeddingView,
                               moduleInput: &parent.isoModuleInput,
                               moduleOutput: parent)
        parent.isoModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildWhiteBalanceViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupWhiteBalanceControl(for: embeddingView,
                                        moduleInput: &parent.whiteBalanceModuleInput,
                                        moduleOutput: parent)
        parent.whiteBalanceModuleInput?.setControl(index: index)
        
       return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildWhiteBalancePresetViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupWhiteBalancePresetControl(for: embeddingView,
                                              moduleInput: &parent.whiteBalancePresetModuleInput,
                                              moduleOutput: parent)
        parent.whiteBalancePresetModuleInput?.setControl(index: index)
        
        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildFormatViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupFormatControl(for: embeddingView,
                                  moduleInput: &parent.formatModuleInput,
                                  moduleOutput: parent)
        parent.formatModuleInput?.setControl(index: index)
        
        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildFrameViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupFrameControl(for: embeddingView,
                                 moduleInput: &parent.frameModuleInput,
                                 moduleOutput: parent)
        parent.frameModuleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildBorderColorViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupBorderColorControl(for: embeddingView,
                                       moduleInput: &parent.borderColorModuleInput,
                                       moduleOutput: parent)
        parent.borderColorModuleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildNoiseViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupNoiseControl(for: embeddingView,
                                 moduleInput: &parent.noiseModuleInput,
                                 moduleOutput: parent)
        parent.noiseModuleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildColorCorrectionViewModel(for index: Int,
                                       moduleInput: inout RangeWithDefaultSwitchControlModuleInput?) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupColorCorrectionControl(for: embeddingView,
                                           moduleInput: &moduleInput,
                                           moduleOutput: parent)
        moduleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildRecipeViewModel(for index: Int, type: ControlType) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        var moduleInput: RangeWithDefaultSwitchControlModuleInput?

        // The same range picker module as the color correction controls
        router.setupColorCorrectionControl(for: embeddingView,
                                           moduleInput: &moduleInput,
                                           moduleOutput: parent)
        moduleInput?.setControl(index: index)
        parent.setRecipeModuleInput(moduleInput, for: type)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildBlackWhiteViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupBlackWhiteControl(for: embeddingView,
                                      moduleInput: &parent.blackWhiteModuleInput,
                                      moduleOutput: parent)
        parent.blackWhiteModuleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildSavePresetViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupSavePresetControl(for: embeddingView,
                                      moduleInput: &parent.savePresetModuleInput,
                                      moduleOutput: parent)
        parent.savePresetModuleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildSelectPresetViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupSelectPresetControl(for: embeddingView,
                                        moduleInput: &parent.selectPresetModuleInput,
                                        moduleOutput: parent)
        parent.selectPresetModuleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildManagePresetsViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupManagePresetsControl(for: embeddingView,
                                         moduleInput: &parent.managePresetsModuleInput,
                                         moduleOutput: parent)
        parent.managePresetsModuleInput?.setControl(index: index)

        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }

    func buildShutterButtonViewModel(for index: Int) -> CollectionCellViewModel {
        let viewModel = ShutterButtonCellViewModel(action: parent.shutterButtonAction)
        parent.shutterButtonInput = viewModel
        
        return viewModel
    }
    
    func buildArrangeViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        router.setupArrangeControl(for: embeddingView,
                                   moduleInput: &parent.arrangeModuleInput,
                                   moduleOutput: parent)
        parent.arrangeModuleInput?.setControl(index: index)
        
        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
    func buildEmptyViewModel(for index: Int) -> CollectionCellViewModel {
        let embeddingView = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
        var moduleInput: SwitchControlModuleInput?
        router.setupEmptyControl(for: embeddingView,
                                 moduleInput: &moduleInput,
                                 moduleOutput: parent)
        moduleInput?.setControl(index: index)
        
        parent.emptyModuleInputMulticast.add(moduleInput)
        
        return ControlContainerCellViewModel(embeddedView: embeddingView)
    }
    
}
