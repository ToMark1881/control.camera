//  VIPER Template created by Vladyslav Vdovychenko
//
//  ManagePresetsViewController.swift
//  control.camera
//

import EZLayout
import UIKit

final class ManagePresetsViewController: BaseViewController {

    // MARK: - Injected

    var output: ManagePresetsViewOutput!
    var dataSource: TableViewDataSource!

    // MARK: - UI Elements

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let presetsTableView = UITableView(frame: .zero, style: .plain)
    private let hintLabel = UILabel()
    private let emptyStateView = ManagePresetsEmptyStateView()

    // MARK: - Private variables

    private var editedIndexPath: IndexPath?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        setupSubviews()
        setupLayout()

        output.onViewDidLoad()
    }

}

// MARK: - ManagePresetsViewInput
extension ManagePresetsViewController: ManagePresetsViewInput {

    func update(with properties: ManagePresetsViewProperties) {
        dataSource.update(with: properties.sections)
        presetsTableView.reloadData()

        subtitleLabel.text = properties.subtitle
        hintLabel.isHidden = properties.isEmptyStateVisible
        emptyStateView.isHidden = !properties.isEmptyStateVisible
    }

}

// MARK: - UITableViewDelegate
extension ManagePresetsViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, completion in
            self?.output.didDeletePreset(at: indexPath.row)
            completion(true)
        }

        deleteAction.image = deleteActionImage()
        deleteAction.backgroundColor = .black
        deleteAction.accessibilityLabel = Constants.deleteTitle

        return UISwipeActionsConfiguration(actions: [deleteAction])
    }

}

// MARK: - Private
private extension ManagePresetsViewController {

    enum Constants {
        static let horizontalInset: CGFloat = 16.0
        static let titleTopOffset: CGFloat = 32.0
        static let subtitleTopOffset: CGFloat = 6.0
        static let tableTopOffset: CGFloat = 18.0
        static let hintHeight: CGFloat = 56.0
        static let deleteTitle = LS.Common.delete
        static let deleteColor = UIColor(red: 1.0, green: 0.42, blue: 0.38, alpha: 1.0)
        static let secondaryTextColor = UIColor.white.withAlphaComponent(0.6)
        static let inactiveCellAlpha: CGFloat = 0.35
    }

    func setupUI() {
        view.backgroundColor = .black

        titleLabel.text = ControlType.managePresets.title
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 28.0)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7
        titleLabel.accessibilityTraits = .header

        subtitleLabel.textColor = Constants.secondaryTextColor
        subtitleLabel.font = .touchSans(weight: .extraLight, size: 12.0)

        presetsTableView.backgroundColor = .clear
        presetsTableView.separatorStyle = .none
        presetsTableView.dataSource = dataSource
        presetsTableView.delegate = self
        presetsTableView.keyboardDismissMode = .onDrag
        presetsTableView.register(PresetTableViewCell.self,
                                  forCellReuseIdentifier: PresetTableViewCell.reuseIdentifier())

        hintLabel.text = LS.Presets.hint
        hintLabel.textColor = Constants.secondaryTextColor
        hintLabel.font = .touchSans(weight: .extraLight, size: 12.0)
        hintLabel.textAlignment = .center
        hintLabel.frame.size.height = Constants.hintHeight
        presetsTableView.tableFooterView = hintLabel

        emptyStateView.isHidden = true

        NotificationCenter.default.addObserver(self,
                                               selector: #selector(nameEditingDidChange(_:)),
                                               name: UITextField.textDidBeginEditingNotification,
                                               object: nil)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(nameEditingDidChange(_:)),
                                               name: UITextField.textDidEndEditingNotification,
                                               object: nil)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(keyboardDidShow),
                                               name: UIResponder.keyboardDidShowNotification,
                                               object: nil)
    }

    func setupSubviews() {
        view.addSubview(titleLabel)
        view.addSubview(subtitleLabel)
        view.addSubview(presetsTableView)
        view.addSubview(emptyStateView)
    }

    func setupLayout() {
        titleLabel.ezl.topToSuperview(offset: Constants.titleTopOffset, usingSafeArea: true)
        titleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset), usingSafeArea: true)

        subtitleLabel.ezl.topToBottom(of: titleLabel, offset: Constants.subtitleTopOffset)
        subtitleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.horizontalInset), usingSafeArea: true)

        presetsTableView.ezl.topToBottom(of: subtitleLabel, offset: Constants.tableTopOffset)
        presetsTableView.ezl.horizontalToSuperview(usingSafeArea: true)
        presetsTableView.ezl.bottomToKeyboard(of: view)

        emptyStateView.ezl.center(in: presetsTableView)
        emptyStateView.ezl.leadingToSuperview(offset: Constants.horizontalInset,
                                              relation: .greaterThanOrEqual,
                                              usingSafeArea: true)
    }

    /// The card being renamed stays bright, the others step back
    @objc func nameEditingDidChange(_ notification: Notification) {
        guard let textField = notification.object as? UITextField else { return }

        let cells = presetsTableView.visibleCells.compactMap { $0 as? PresetTableViewCell }

        guard let editedCell = cells.first(where: { $0.owns(textField) }) else { return }

        editedIndexPath = textField.isFirstResponder ? presetsTableView.indexPath(for: editedCell) : nil

        cells.forEach {
            let isInactive = textField.isFirstResponder && !$0.owns(textField)
            $0.contentView.alpha = isInactive ? Constants.inactiveCellAlpha : 1.0
        }
    }

    /// The list shrinks with the keyboard, which can leave the edited card below the fold
    @objc func keyboardDidShow() {
        guard let editedIndexPath = editedIndexPath else { return }

        presetsTableView.scrollToRow(at: editedIndexPath, at: .none, animated: true)
    }

    func deleteActionImage() -> UIImage {
        let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.touchSans(weight: .bold, size: 12.0),
                                                         .foregroundColor: Constants.deleteColor]
        let title = NSAttributedString(string: Constants.deleteTitle, attributes: attributes)

        let image = UIGraphicsImageRenderer(size: title.size()).image { _ in
            title.draw(at: .zero)
        }

        // Swipe actions tint template images white
        return image.withRenderingMode(.alwaysOriginal)
    }

}

/// Shown instead of the list: a stack of blank preset cards
/// with the Save Preset module the user should look for
private final class ManagePresetsEmptyStateView: UIView {

    private enum Constants {
        static let illustrationSize = CGSize(width: 280.0, height: 170.0)
        static let cardHeight: CGFloat = 110.0
        static let cardsStep: CGFloat = 10.0
        static let cardsNarrowing: CGFloat = 12.0
        static let cardContentInset: CGFloat = 14.0
        static let namePlaceholderSize = CGSize(width: 110.0, height: 14.0)
        static let tilesTopOffset: CGFloat = 12.0
        static let tilesSpacing: CGFloat = 6.0
        static let tilesCount = 4
        static let tileCornerRadius: CGFloat = 8.0
        static let moduleSize = CGSize(width: 80.0, height: 80.0)
        static let moduleHaloInset: CGFloat = 6.0
        static let moduleCornerRadius: CGFloat = 10.0
        static let titleTopOffset: CGFloat = 24.0
        static let messageTopOffset: CGFloat = 16.0
        static let messageWidth: CGFloat = 270.0
    }

    private let illustrationView = UIView()
    private let backCardView = DashedCardView(dashAlpha: 0.14)
    private let middleCardView = DashedCardView(dashAlpha: 0.2)
    private let frontCardView = DashedCardView(dashAlpha: 0.35)
    private let namePlaceholderView = UIView()
    private let tilesStackView = UIStackView()
    private let moduleHaloView = UIView()
    private let moduleView = UIView()
    private let moduleLabelsStackView = UIStackView()
    private let moduleTitleLabel = UILabel()
    private let moduleValueLabel = UILabel()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)

        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupAppearance() {
        illustrationView.isAccessibilityElement = false

        namePlaceholderView.backgroundColor = UIColor.white.withAlphaComponent(0.16)
        namePlaceholderView.layer.cornerRadius = 4.0

        tilesStackView.spacing = Constants.tilesSpacing
        tilesStackView.distribution = .fillEqually

        moduleHaloView.backgroundColor = .black
        moduleHaloView.layer.cornerRadius = Constants.moduleCornerRadius + Constants.moduleHaloInset

        moduleView.layer.cornerRadius = Constants.moduleCornerRadius
        moduleView.layer.borderWidth = 1.0
        moduleView.layer.borderColor = UIColor.Control.yellow.cgColor

        moduleLabelsStackView.axis = .vertical
        moduleLabelsStackView.alignment = .center

        moduleTitleLabel.text = LS.Common.save
        moduleTitleLabel.textColor = .white
        moduleTitleLabel.font = .touchSans(weight: .bold, size: 12.0)

        moduleValueLabel.text = LS.Presets.illustrationValue
        moduleValueLabel.textColor = .white
        moduleValueLabel.font = .touchSans(weight: .extraLight, size: 12.0)

        titleLabel.text = LS.Presets.emptyTitle
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 20.0)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0

        messageLabel.text = LS.Presets.emptyText
        messageLabel.textColor = UIColor.white.withAlphaComponent(0.7)
        messageLabel.font = .touchSans(weight: .extraLight, size: 14.0)
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
    }

    private func setupSubviews() {
        addSubview(illustrationView)
        addSubview(titleLabel)
        addSubview(messageLabel)

        illustrationView.addSubview(backCardView)
        illustrationView.addSubview(middleCardView)
        illustrationView.addSubview(frontCardView)
        illustrationView.addSubview(moduleHaloView)

        frontCardView.addSubview(namePlaceholderView)
        frontCardView.addSubview(tilesStackView)

        (0..<Constants.tilesCount).forEach { _ in
            let tileView = UIView()
            tileView.backgroundColor = UIColor.white.withAlphaComponent(0.08)
            tileView.layer.cornerRadius = Constants.tileCornerRadius
            tilesStackView.addArrangedSubview(tileView)
        }

        moduleHaloView.addSubview(moduleView)
        moduleView.addSubview(moduleLabelsStackView)

        moduleLabelsStackView.addArrangedSubview(moduleTitleLabel)
        moduleLabelsStackView.addArrangedSubview(moduleValueLabel)
    }

    private func setupLayout() {
        illustrationView.ezl.topToSuperview()
        illustrationView.ezl.centerXToSuperview()
        illustrationView.ezl.size(Constants.illustrationSize)

        backCardView.ezl.topToSuperview()
        backCardView.ezl.horizontalToSuperview(insets: .horizontal(Constants.cardsNarrowing * 2.0))
        backCardView.ezl.height(Constants.cardHeight)

        middleCardView.ezl.topToSuperview(offset: Constants.cardsStep)
        middleCardView.ezl.horizontalToSuperview(insets: .horizontal(Constants.cardsNarrowing))
        middleCardView.ezl.height(Constants.cardHeight)

        frontCardView.ezl.topToSuperview(offset: Constants.cardsStep * 2.0)
        frontCardView.ezl.horizontalToSuperview()
        frontCardView.ezl.height(Constants.cardHeight)

        namePlaceholderView.ezl.originToSuperview(insets: .uniform(Constants.cardContentInset))
        namePlaceholderView.ezl.size(Constants.namePlaceholderSize)

        tilesStackView.ezl.topToBottom(of: namePlaceholderView, offset: Constants.tilesTopOffset)
        tilesStackView.ezl.horizontalToSuperview(insets: .horizontal(Constants.cardContentInset))
        tilesStackView.ezl.bottomToSuperview(offset: -Constants.cardContentInset)

        moduleHaloView.ezl.bottomToSuperview(offset: Constants.moduleHaloInset)
        moduleHaloView.ezl.centerXToSuperview()

        moduleView.ezl.edgesToSuperview(insets: .uniform(Constants.moduleHaloInset))
        moduleView.ezl.size(Constants.moduleSize)

        moduleLabelsStackView.ezl.centerInSuperview()

        titleLabel.ezl.topToBottom(of: illustrationView, offset: Constants.titleTopOffset)
        titleLabel.ezl.horizontalToSuperview()

        messageLabel.ezl.topToBottom(of: titleLabel, offset: Constants.messageTopOffset)
        messageLabel.ezl.horizontalToSuperview()
        messageLabel.ezl.bottomToSuperview()
        messageLabel.ezl.width(Constants.messageWidth)
    }

}

private final class DashedCardView: UIView {

    private enum Constants {
        static let cornerRadius: CGFloat = 10.0
        static let dashPattern: [NSNumber] = [4, 3]
    }

    override class var layerClass: AnyClass {
        return CAShapeLayer.self
    }

    init(dashAlpha: CGFloat) {
        super.init(frame: .zero)

        guard let shapeLayer = layer as? CAShapeLayer else { return }

        shapeLayer.fillColor = UIColor.black.cgColor
        shapeLayer.strokeColor = UIColor.white.withAlphaComponent(dashAlpha).cgColor
        shapeLayer.lineDashPattern = Constants.dashPattern
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        (layer as? CAShapeLayer)?.path = UIBezierPath(roundedRect: bounds,
                                                      cornerRadius: Constants.cornerRadius).cgPath
    }

}
