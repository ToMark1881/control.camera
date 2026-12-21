//  VIPER Template created by Vladyslav Vdovychenko
//  
//  OnboardingViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import UIKit

class OnboardingViewController: BaseViewController {
    
    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var galleryPermissionButton: UIButton!
    @IBOutlet weak var cameraPermissionButton: UIButton!
    @IBOutlet weak var openCameraButton: ControlCameraButton!
        
    //MARK: - Injected
    var output: OnboardingViewOutputProtocol!
    var dataSource: CollectionViewDataSource!

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        output.onViewDidLoad()
    }
    
    @IBAction func didTapOnOpenCameraButton(_ sender: Any) {
        output.didTapOnCameraButton()
    }
    
    @IBAction func didTapOnCameraPermissionButton(_ sender: Any) {
        output.didTapOnCameraPermissionButton()
    }
    
    @IBAction func didTapOnGalleryPermissionButton(_ sender: Any) {
        output.didTapOnGalleyPermissionButton()
    }
    
}

extension OnboardingViewController: OnboardingViewInputProtocol {
    
    func setup(with props: OnboardingViewProps) {
        openCameraButton.setup(with: props.cameraButtonStyle)
        galleryPermissionButton.isHidden = !props.shouldShowGalleryPermissionButton
        cameraPermissionButton.isHidden = !props.shouldShowCameraPermissionButton
        
        dataSource.update(with: props.sections)
        collectionView.reloadData()
    }

}

extension OnboardingViewController: UICollectionViewDelegateFlowLayout {
    
    /// Spreads the controls over the whole width. When they do not fit, they stay side by side and scroll
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        let itemsCount = CGFloat(collectionView.numberOfItems(inSection: section))
        
        guard let layout = collectionViewLayout as? UICollectionViewFlowLayout, itemsCount > 1 else { return 0 }
        
        let freeWidth = collectionView.bounds.width - layout.itemSize.width * itemsCount
        
        return max(0, freeWidth / (itemsCount - 1))
    }
    
}

private extension OnboardingViewController {
    
    func setupUI() {
        collectionView.dataSource = dataSource
        collectionView.delegate = self
        ControlContainerCollectionViewCell.registerFor(collectionView: collectionView)
    }
    
}
