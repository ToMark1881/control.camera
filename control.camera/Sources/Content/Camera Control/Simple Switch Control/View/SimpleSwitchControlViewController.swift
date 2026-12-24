//  VIPER Template created by Vladyslav Vdovychenko
//  
//  SimpleSwitchControlViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import EZLayout
import UIKit

class SimpleSwitchControlViewController: BaseSwitchControlViewController {
    
    private enum Constants {
        static let valueMinimumBottomOffset: CGFloat = 4.0
    }
    
    //MARK: - Injected
    var output: SimpleSwitchControlViewOutputProtocol!

    // MARK: - UI Elements
    
    private let switchValueLabel = UILabel()

    // MARK: - Private variables

    private var isEnabled = true
    private var isValueHighlighted = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        output.onViewDidLoad()
        setupControllerForSimpleSwitch()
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

    override func setValueHighlighted(_ isHighlighted: Bool) {
        isValueHighlighted = isHighlighted
        updateValueColor()
    }
    
}

extension SimpleSwitchControlViewController: SimpleSwitchControlViewInputProtocol {
    
    func update(with props: SimpleSwitchViewProps) {
        setTitle(props.title)
        switchValueLabel.text = props.currentValue
        drumView.setCallout(value: props.currentValue)
    }
    
    func setEnabled(_ isEnabled: Bool) {
        self.isEnabled = isEnabled
        updateValueColor()
        switchNameLabel.textColor = isEnabled ? .white : .gray
        view.isUserInteractionEnabled = isEnabled
    }
    
    func setArrangeable(disabled: Bool) {
        if disabled {
            view.gestureRecognizers?.forEach({ view.removeGestureRecognizer($0) })
        } else {
            setupControllerForSimpleSwitch()
        }
    }
    
    func updateTitle(_ title: String) {
        setTitle(title)
    }
    
}

private extension SimpleSwitchControlViewController {

    func updateValueColor() {
        switchValueLabel.textColor = isEnabled ? (isValueHighlighted ? UIColor.Control.yellow : .white) : .gray
    }
    
    func setupControllerForSimpleSwitch() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(didTapOnSwitch))
        self.view.addGestureRecognizer(tap)
        
        let pan = UIPanGestureRecognizer(target: self, action: #selector(didPanOnSwitch))
        self.view.addGestureRecognizer(pan)
    }
    
    @objc func didTapOnSwitch(_ sender: UITapGestureRecognizer) {
        guard sender.state == .ended else { return }
        
        drumView.click()
        output.didChangeSimpleSwitchValue()
    }
    
    @objc func didPanOnSwitch(_ sender: UIPanGestureRecognizer) {
        guard sender.state == .ended else { return }
        
        drumView.click()
        output.didChangeSimpleSwitchValue()
    }
    
}
