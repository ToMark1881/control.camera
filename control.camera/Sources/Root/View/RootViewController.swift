//  VIPER Template created by Vladyslav Vdovychenko
//  
//  RootViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 30.08.2022.
//

import EZLayout
import UIKit

class RootViewController: BaseViewController {
    
    //MARK: - Injected
    var output: RootViewOutputProtocol!
    
    // MARK: - UI Elements

    private let logoEllipseImageView = UIImageView(image: UIImage(named: "Ellipse from Logo"))
    private let logoImageView = UIImageView(image: UIImage(named: "Logo without Ellipse"))

    private var hasAppeared = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupSubviews()
        setupLayout()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        // Appears again when the onboarding closes
        guard !hasAppeared else { return }

        hasAppeared = true
        output.onFirstAppearance()
    }

}

extension RootViewController: RootViewInputProtocol {

    func playLogoAnimation() {
        animateEllipse()
    }

}

private extension RootViewController {

    /// The same metrics as in the launch screen: the logo must not jump when the app starts
    enum Constants {
        static let logoEllipseSize = CGSize(width: 100.0, height: 100.0)
        static let logoSize = CGSize(width: 164.0, height: 164.0)
    }

    func setupUI() {
        view.backgroundColor = .black

        logoEllipseImageView.contentMode = .scaleAspectFit
        logoImageView.contentMode = .scaleAspectFit
    }

    func setupSubviews() {
        view.addSubview(logoEllipseImageView)
        view.addSubview(logoImageView)
    }

    func setupLayout() {
        logoEllipseImageView.ezl.centerInSuperview()
        logoEllipseImageView.ezl.size(Constants.logoEllipseSize)

        logoImageView.ezl.centerInSuperview()
        logoImageView.ezl.size(Constants.logoSize)
    }

    func animateEllipse() {
        let startTransformation = CGAffineTransform(scaleX: 0.6, y: 0.6)
        let finalTransformation = CGAffineTransform(scaleX: 1.0, y: 1.0)
        
        UIView.animate(withDuration: 0.3,
                       delay: 0.3,
                       usingSpringWithDamping: 1,
                       initialSpringVelocity: 0.5,
                       options: [],
                       animations: { [weak self] in
            self?.logoEllipseImageView.transform = startTransformation
        }) { [weak self] _ in
            UIView.animate(withDuration: 0.5,
                           delay: 0.0,
                           usingSpringWithDamping: 0.3,
                           initialSpringVelocity: 0.3,
                           options: [],
                           animations: { [weak self] in
                self?.logoEllipseImageView.transform = finalTransformation
            }) { [weak self] _ in
                self?.output.didFinishLogoAnimation()
            }
        }
    }
    
}
