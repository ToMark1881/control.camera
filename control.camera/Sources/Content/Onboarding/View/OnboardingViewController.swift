//  VIPER Template created by Vladyslav Vdovychenko
//  
//  OnboardingViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.10.2022.
//

import EZLayout
import UIKit

class OnboardingViewController: BaseViewController {
    
    // MARK: - Injected

    var output: OnboardingViewOutputProtocol!
    var dataSource: CollectionViewDataSource!

    // MARK: - UI Elements

    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let hintLabel = UILabel()
    private let collectionViewLayout = AlignedCollectionViewFlowLayout()
    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: collectionViewLayout)
    private let featuresLabel = UILabel()
    private let permissionsStackView = UIStackView()
    private let cameraPermissionButton = UIButton(type: .system)
    private let galleryPermissionButton = UIButton(type: .system)
    private let openCameraButton = ControlCameraButton(type: .system)

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupSubviews()
        setupLayout()

        output.onViewDidLoad()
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

    enum Constants {
        static let horizontalInset: CGFloat = 20.0
        static let titleTopOffset: CGFloat = 40.0
        static let titleFontSize: CGFloat = 28.0
        static let textFontSize: CGFloat = 18.0
        static let sectionSpacing: CGFloat = 24.0
        static let controlSize = CGSize(width: 110.0, height: 110.0)
        static let permissionsTopOffset: CGFloat = 20.0
        static let permissionsSpacing: CGFloat = 8.0
        static let permissionFontSize: CGFloat = 16.0
        static let buttonFontSize: CGFloat = 18.0
        static let buttonSize = CGSize(width: 280.0, height: 50.0)
        static let buttonBottomOffset: CGFloat = -20.0
    }

    func setupUI() {
        view.backgroundColor = .black
        contentView.backgroundColor = .black

        setupLabels()
        setupCollectionView()
        setupButtons()
    }

    func setupLabels() {
        let titleFont = UIFont.touchSans(weight: .semiBold, size: Constants.titleFontSize)
        let title = NSMutableAttributedString(string: "Welcome to\n",
                                              attributes: [.font: titleFont, .foregroundColor: UIColor.white])
        title.append(NSAttributedString(string: "control.camera",
                                        attributes: [.font: titleFont, .foregroundColor: UIColor.Control.yellow]))
        titleLabel.attributedText = title
        titleLabel.numberOfLines = 0

        descriptionLabel.text = "Create new visual style with custom camera control modules and effect presets."
        hintLabel.text = "Slide to change it on the fly to get that desired look and feel."
        featuresLabel.text = """
        • Each state can be saved as a new camera preset to use it later.
        • Get more modules in PRO version.
        """

        [descriptionLabel, hintLabel, featuresLabel].forEach({
            $0.font = .touchSans(weight: .regular, size: Constants.textFontSize)
            $0.textColor = .white
            $0.numberOfLines = 0
        })
    }

    func setupCollectionView() {
        collectionViewLayout.scrollDirection = .horizontal
        collectionViewLayout.itemSize = Constants.controlSize
        collectionViewLayout.minimumLineSpacing = 0.0
        collectionViewLayout.minimumInteritemSpacing = 0.0

        collectionView.backgroundColor = .clear
        collectionView.clipsToBounds = false
        collectionView.isPagingEnabled = true
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.dataSource = dataSource
        collectionView.delegate = self
        ControlContainerCollectionViewCell.registerFor(collectionView: collectionView)
    }

    func setupButtons() {
        permissionsStackView.axis = .vertical
        permissionsStackView.spacing = Constants.permissionsSpacing

        cameraPermissionButton.setTitle("Give camera permission", for: .normal)
        galleryPermissionButton.setTitle("Give gallery permission", for: .normal)
        [cameraPermissionButton, galleryPermissionButton].forEach({
            $0.titleLabel?.font = .touchSans(weight: .semiBold, size: Constants.permissionFontSize)
            $0.setTitleColor(UIColor.Control.yellow, for: .normal)
        })

        openCameraButton.setTitle("Go to Camera", for: .normal)
        openCameraButton.titleLabel?.font = .touchSans(weight: .semiBold, size: Constants.buttonFontSize)

        cameraPermissionButton.addAction(UIAction { [weak self] _ in
            self?.output.didTapOnCameraPermissionButton()
        }, for: .touchUpInside)
        galleryPermissionButton.addAction(UIAction { [weak self] _ in
            self?.output.didTapOnGalleyPermissionButton()
        }, for: .touchUpInside)
        openCameraButton.addAction(UIAction { [weak self] _ in
            self?.output.didTapOnCameraButton()
        }, for: .touchUpInside)
    }

    func setupSubviews() {
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)

        contentView.addSubview(titleLabel)
        contentView.addSubview(descriptionLabel)
        contentView.addSubview(hintLabel)
        contentView.addSubview(collectionView)
        contentView.addSubview(featuresLabel)
        contentView.addSubview(openCameraButton)
        contentView.addSubview(permissionsStackView)

        permissionsStackView.addArrangedSubview(cameraPermissionButton)
        permissionsStackView.addArrangedSubview(galleryPermissionButton)
    }

    func setupLayout() {
        scrollView.ezl.edgesToSuperview(usingSafeArea: true)

        // The content fills the screen and scrolls when it does not fit
        contentView.ezl.edgesToSuperview()
        contentView.ezl.width(to: scrollView)
        contentView.ezl.height(to: scrollView, priority: .defaultLow)

        [titleLabel, descriptionLabel, hintLabel, collectionView, featuresLabel].forEach({
            $0.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset))
        })

        titleLabel.ezl.topToSuperview(offset: Constants.titleTopOffset)
        descriptionLabel.ezl.topToBottom(of: titleLabel, offset: Constants.sectionSpacing)
        hintLabel.ezl.topToBottom(of: descriptionLabel, offset: Constants.sectionSpacing)

        collectionView.ezl.topToBottom(of: hintLabel, offset: Constants.sectionSpacing)
        collectionView.ezl.height(Constants.controlSize.height)

        featuresLabel.ezl.topToBottom(of: collectionView, offset: Constants.sectionSpacing)

        permissionsStackView.ezl.topToBottom(of: featuresLabel, offset: Constants.permissionsTopOffset)
        permissionsStackView.ezl.centerXToSuperview()

        openCameraButton.ezl.topToBottom(of: permissionsStackView,
                                         offset: Constants.sectionSpacing,
                                         relation: .greaterThanOrEqual)
        openCameraButton.ezl.centerXToSuperview()
        openCameraButton.ezl.bottomToSuperview(offset: Constants.buttonBottomOffset)
        openCameraButton.ezl.size(Constants.buttonSize)
    }

}
