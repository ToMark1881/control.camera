//  VIPER Template created by Vladyslav Vdovychenko
//  
//  ControlsListViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 29.03.2024.
//

import UIKit

final class ControlsListViewController: BaseViewController {
    
    // MARK: - Injected
    
    var output: ControlsListViewOutput!
    var dataSource: TableViewDataSource!

    // MARK: - Outlets
    
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var buttonContainer: UIView!
    @IBOutlet weak var actionButton: ControlCameraButton!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        output.onViewDidLoad()
    }
    
    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)

        scrollToSelectedControl()
    }

    @IBAction func didTapOnActionButton(_ sender: Any) {
        output.onActionButtonTap()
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
    
    func setupUI() {
        tableView.dataSource = dataSource
        tableView.delegate = self
        
        ControlTableViewCell.registerFor(tableView: tableView)
        tableView.register(ControlGroupHeaderView.self,
                           forHeaderFooterViewReuseIdentifier: ControlGroupHeaderView.reuseIdentifier())
    }

    /// The selected control can be below the visible part of the list
    func scrollToSelectedControl() {
        let models = dataSource.sections.flatMap({ $0.items })

        guard let selectedModel = models.first(where: { ($0 as? ControlCellViewModel)?.isSelected == true }),
              let indexPath = dataSource.indexPathForObject(selectedModel) else {
            return
        }

        // The table has its final height only after the layout
        view.layoutIfNeeded()
        tableView.scrollToRow(at: indexPath, at: .middle, animated: false)
    }
    
}
