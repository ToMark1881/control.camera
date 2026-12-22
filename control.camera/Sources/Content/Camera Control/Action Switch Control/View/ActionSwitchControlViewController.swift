//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ActionSwitchControlViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import EZLayout
import UIKit

class ActionSwitchControlViewController: BaseSwitchControlViewController {
    
    private enum Constants {
        static let valueMinimumBottomOffset: CGFloat = 4.0
    }
    
    //MARK: - Injected
    var output: ActionSwitchControlViewOutputProtocol!

    // MARK: - UI Elements
    
    private let switchValueLabel = UILabel()
    
    override var frameVerticalInset: CGFloat {
        return 5.0
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        output.onViewDidLoad()
        setupControllerForActionSwitch()
    }
    
    override func setupUI() {
        super.setupUI()
        
        setupLabel(switchValueLabel)
        switchValueLabel.numberOfLines = 0
        drumView.fadingViews.append(switchValueLabel)
        
        arrangeButton.addAction(UIAction { [weak self] _ in self?.output.onArrangeButtonTap() }, for: .touchUpInside)
    }
    
    override func setupSubviews() {
        super.setupSubviews()
        
        view.insertSubview(switchValueLabel, belowSubview: arrangeButton)
    }
    
    override func setupLayout() {
        super.setupLayout()
        
        switchValueLabel.ezl.top(to: view, view.centerYAnchor, offset: Self.centerSpacing)
        switchValueLabel.ezl.bottom(to: view, offset: -Constants.valueMinimumBottomOffset, relation: .lessThanOrEqual)
        pinToFrameSides(switchValueLabel)
    }
    
}

extension ActionSwitchControlViewController: ActionSwitchControlViewInputProtocol {
    
    func update(with props: ActionSwitchViewProps) {
        setTitle(props.title)
        switchValueLabel.text = props.description
    }
    
    func setEnabled(_ isEnabled: Bool) {
        switchValueLabel.textColor = isEnabled ? .white : .gray
        switchNameLabel.textColor = isEnabled ? .white : .gray
        view.isUserInteractionEnabled = isEnabled
    }
    
    func setArrangeable(disabled: Bool) {
        if disabled {
            view.gestureRecognizers?.forEach({ view.removeGestureRecognizer($0) })
        } else {
            setupControllerForActionSwitch()
        }
    }
    
    func changeAppearanceDuringArrangement(_ isActive: Bool) {
        switchNameLabel.textColor = isActive ? UIColor.Control.yellow : ApplicationColors.textLabelColor()
        switchValueLabel.textColor = isActive ? UIColor.Control.yellow : ApplicationColors.textLabelColor()
    }
    
    func updateTitle(_ title: String) {
        setTitle(title)
    }
    
}

private extension ActionSwitchControlViewController {
    
    func setupControllerForActionSwitch() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(didTapOnSwitch))
        self.view.addGestureRecognizer(tap)
    }
    
    @objc func didTapOnSwitch(_ sender: UITapGestureRecognizer) {
        guard sender.state == .ended else { return }
        
        drumView.click()
        output.didTapOnSwitch()
    }
    
}
