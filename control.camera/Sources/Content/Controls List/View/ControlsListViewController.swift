//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ControlsListViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import EZLayout
import UIKit

final class ControlsListViewController: BaseViewController {
    
    // MARK: - Injected
    
    var output: ControlsListViewOutput!
    var dataSource: TableViewDataSource!

    // MARK: - UI Elements

    private let titleLabel = UILabel()
    private let contentStackView = UIStackView()
    private let tableView = UITableView()
    /// The stack view gives the place of the hidden button to the table
    private let buttonContainer = UIView()
    private let actionButton = ControlCameraButton(type: .system)

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupSubviews()
        setupLayout()

        output.onViewDidLoad()
    }
    
    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)

        scrollToSelectedControl()
    }

}

extension ControlsListViewController: ControlsListViewInput {

    func update(with properties: ControlsListViewProperties) {
        dataSource.update(with: properties.sections)
        tableView.reloadData()
        
        actionButton.setup(with: properties.actionButtonStyle)
        actionButton.setTitle(properties.actionButtonTitle, for: .normal)
        buttonContainer.isHidden = properties.actionButtonTitle == nil
    }
    
}

extension ControlsListViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let model = dataSource.objectAtIndexPath(indexPath)

        output.didSelect(model: model)
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard let headerViewModel = dataSource.sections[safe: section]?.header as? ControlGroupHeaderViewModel,
              let headerView = tableView.dequeueReusableHeaderFooterView(withIdentifier: ControlGroupHeaderView.reuseIdentifier()) as? ControlGroupHeaderView else {
            return nil
        }

        headerViewModel.setup(on: headerView)

        return headerView
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        guard dataSource.sections[safe: section]?.header != nil else {
            return 0.0
        }

        return ControlGroupHeaderView.preferredHeight
    }

}

private extension ControlsListViewController {

    enum Constants {
        static let titleFontSize: CGFloat = 28.0
        static let titleOffset: CGFloat = 20.0
        static let contentTopOffset: CGFloat = 20.0
        static let rowHeight: CGFloat = 42.0
        static let buttonFontSize: CGFloat = 18.0
        static let buttonSize = CGSize(width: 280.0, height: 50.0)
    }

    func setupUI() {
        view.backgroundColor = .black

        titleLabel.text = LS.ControlsList.title
        titleLabel.font = .touchSans(weight: .bold, size: Constants.titleFontSize)
        titleLabel.textColor = .white

        contentStackView.axis = .vertical

        actionButton.titleLabel?.font = .touchSans(weight: .semiBold, size: Constants.buttonFontSize)
        actionButton.addAction(UIAction { [weak self] _ in self?.output.onActionButtonTap() }, for: .touchUpInside)

        setupTableView()
    }

    func setupTableView() {
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = Constants.rowHeight
        tableView.alwaysBounceVertical = true
        tableView.dataSource = dataSource
        tableView.delegate = self
        
        ControlTableViewCell.registerFor(tableView: tableView)
        tableView.register(ControlGroupHeaderView.self,
                           forHeaderFooterViewReuseIdentifier: ControlGroupHeaderView.reuseIdentifier())
    }

    func setupSubviews() {
        view.addSubview(titleLabel)
        view.addSubview(contentStackView)
        contentStackView.addArrangedSubview(tableView)
        contentStackView.addArrangedSubview(buttonContainer)
        buttonContainer.addSubview(actionButton)
    }

    func setupLayout() {
        titleLabel.ezl.topToSuperview(offset: Constants.titleOffset, usingSafeArea: true)
        titleLabel.ezl.horizontalToSuperview(insets: .horizontal(Constants.titleOffset), usingSafeArea: true)

        contentStackView.ezl.topToBottom(of: titleLabel, offset: Constants.contentTopOffset)
        contentStackView.ezl.edgesToSuperview(excluding: .top, usingSafeArea: true)

        actionButton.ezl.verticalToSuperview()
        actionButton.ezl.centerXToSuperview()
        actionButton.ezl.size(Constants.buttonSize)
    }

    /// The selected control can be below the visible part of the list
    func scrollToSelectedControl() {
        let models = dataSource.sections.flatMap({ $0.items })

        guard let selectedModel = models.first(where: { ($0 as? ControlCellViewModel)?.isSelected == true }),
              let indexPath = dataSource.indexPathForObject(selectedModel) else {
            return
        }

        // The table has its final height only after the layout,
        // and the layout of the view stops at the stack view
        view.layoutIfNeeded()
        contentStackView.layoutIfNeeded()
        tableView.scrollToRow(at: indexPath, at: .middle, animated: false)
    }
    
}
