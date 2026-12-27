//  VIPER Template created by Vladyslav Vdovychenko
//
//  SavingRingView.swift
//  control.camera
//

import UIKit

/// The arc that runs around the Save button while the photo is being saved
final class SavingRingView: UIView {

    private enum Constants {
        static let lineWidth: CGFloat = 4.0
        static let arcLength: CGFloat = 0.4
        static let turnDuration: TimeInterval = 1.0
        static let animationKey = "turn"
    }

    override class var layerClass: AnyClass {
        return CAShapeLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)

        isHidden = true
        isUserInteractionEnabled = false

        shapeLayer?.fillColor = nil
        shapeLayer?.strokeColor = UIColor.Control.yellow.cgColor
        shapeLayer?.lineWidth = Constants.lineWidth
        shapeLayer?.lineCap = .round
        shapeLayer?.strokeEnd = Constants.arcLength
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        let inset = Constants.lineWidth / 2.0
        shapeLayer?.path = UIBezierPath(ovalIn: bounds.insetBy(dx: inset, dy: inset)).cgPath
    }

    func setRunning(_ isRunning: Bool) {
        guard isRunning == isHidden else { return }

        isHidden = !isRunning
        layer.removeAnimation(forKey: Constants.animationKey)

        guard isRunning else { return }

        let animation = CABasicAnimation(keyPath: "transform.rotation.z")
        animation.toValue = 2.0 * CGFloat.pi
        animation.duration = Constants.turnDuration
        animation.repeatCount = .infinity
        // It goes on after the app comes back
        animation.isRemovedOnCompletion = false
        layer.add(animation, forKey: Constants.animationKey)
    }

    private var shapeLayer: CAShapeLayer? {
        return layer as? CAShapeLayer
    }

}
