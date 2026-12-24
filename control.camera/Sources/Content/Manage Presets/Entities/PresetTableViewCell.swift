//
//  PresetTableViewCell.swift
//  control.camera
//

import EZLayout
import UIKit

final class PresetTableViewCell: UITableViewCell {

    // MARK: - UI Elements

    private let cardView = UIView()
    private let nameTextField = UITextField()
    private let detailLabel = UILabel()
    private let contentStackView = UIStackView()
    private let baseSettingsLabel = UILabel()

    // MARK: - Private variables

    private var settingsCountText: String?
    private var maxNameLength = Int.max
    private var onRename: ((String) -> Void)?

    // MARK: - Lifecycle

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    override func prepareForReuse() {
        super.prepareForReuse()

        onRename = nil
        contentView.alpha = 1.0
        removeParameterRows()
    }

    func setup(with viewModel: PresetCellViewModel) {
        nameTextField.text = viewModel.name
        settingsCountText = viewModel.settingsCountText
        maxNameLength = viewModel.maxNameLength
        onRename = viewModel.onRename

        baseSettingsLabel.text = viewModel.baseSettingsText
        baseSettingsLabel.isHidden = !viewModel.parameters.isEmpty

        removeParameterRows()
        addParameterRows(for: viewModel.parameters)
        updateEditingState()
    }

    func owns(_ textField: UITextField) -> Bool {
        return textField === nameTextField
    }

}

// MARK: - UITextFieldDelegate
extension PresetTableViewCell: UITextFieldDelegate {

    func textField(_ textField: UITextField,
                   shouldChangeCharactersIn range: NSRange,
                   replacementString string: String) -> Bool {
        let currentText = textField.text ?? ""

        guard let textRange = Range(range, in: currentText) else { return false }

        let newText = currentText.replacingCharacters(in: textRange, with: string)

        // A name saved before the limit existed may be longer: it can still be shortened
        return newText.count <= maxNameLength || newText.count < currentText.count
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        updateEditingState()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()

        return true
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        updateEditingState()
        onRename?(textField.text ?? "")
    }

}

// MARK: - Private
private extension PresetTableViewCell {

    enum Constants {
        static let cardInsets: UIEdgeInsets = .horizontal(16.0) + .vertical(6.0)
        static let cardCornerRadius: CGFloat = 10.0
        static let cardBorderWidth: CGFloat = 1.0
        static let cardBorderColor = UIColor.white.withAlphaComponent(0.2)
        static let contentInset: CGFloat = 14.0
        static let nameHeight: CGFloat = 24.0
        static let detailLeadingOffset: CGFloat = 8.0
        static let contentTopOffset: CGFloat = 12.0
        static let parametersSpacing: CGFloat = 6.0
        static let parametersPerRow = 4
        static let secondaryTextColor = UIColor.white.withAlphaComponent(0.6)
        static let yieldingPriority = UILayoutPriority(999)
    }

    func commonInit() {
        setupAppearance()
        setupSubviews()
        setupLayout()
    }

    func setupAppearance() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        cardView.backgroundColor = .black
        cardView.layer.cornerRadius = Constants.cardCornerRadius
        cardView.layer.borderWidth = Constants.cardBorderWidth

        nameTextField.textColor = .white
        nameTextField.tintColor = UIColor.Control.yellow
        nameTextField.font = .touchSans(weight: .bold, size: 20.0)
        nameTextField.returnKeyType = .done
        nameTextField.autocorrectionType = .no
        nameTextField.delegate = self
        nameTextField.accessibilityHint = LS.Presets.renameHint
        nameTextField.addAction(UIAction { [weak self] _ in self?.updateEditingState() }, for: .editingChanged)

        detailLabel.font = .touchSans(weight: .extraLight, size: 12.0)
        detailLabel.textAlignment = .right
        detailLabel.ezl.setHugging(.required, for: .horizontal)
        detailLabel.ezl.setCompressionResistance(.required, for: .horizontal)

        contentStackView.axis = .vertical
        contentStackView.spacing = Constants.parametersSpacing

        baseSettingsLabel.textColor = Constants.secondaryTextColor
        baseSettingsLabel.font = .touchSans(weight: .extraLight, size: 12.0)
        baseSettingsLabel.numberOfLines = 0
    }

    func setupSubviews() {
        contentView.addSubview(cardView)

        cardView.addSubview(nameTextField)
        cardView.addSubview(detailLabel)
        cardView.addSubview(contentStackView)

        contentStackView.addArrangedSubview(baseSettingsLabel)
    }

    func setupLayout() {
        cardView.ezl.edgesToSuperview(excluding: .bottom, insets: Constants.cardInsets)
        cardView.ezl.bottomToSuperview(offset: -Constants.cardInsets.bottom, priority: Constants.yieldingPriority)

        nameTextField.ezl.topToSuperview(offset: Constants.contentInset)
        nameTextField.ezl.leadingToSuperview(offset: Constants.contentInset)
        nameTextField.ezl.height(Constants.nameHeight)

        detailLabel.ezl.centerY(to: nameTextField)
        detailLabel.ezl.leadingToTrailing(of: nameTextField, offset: Constants.detailLeadingOffset)
        detailLabel.ezl.trailingToSuperview(offset: Constants.contentInset)

        contentStackView.ezl.topToBottom(of: nameTextField, offset: Constants.contentTopOffset)
        contentStackView.ezl.horizontalToSuperview(insets: .horizontal(Constants.contentInset))
        contentStackView.ezl.bottomToSuperview(offset: -Constants.contentInset)
    }

    func updateEditingState() {
        let isEditing = nameTextField.isFirstResponder

        cardView.layer.borderColor = (isEditing ? UIColor.Control.yellow : Constants.cardBorderColor).cgColor

        detailLabel.textColor = isEditing ? UIColor.Control.yellow : Constants.secondaryTextColor
        detailLabel.text = isEditing
            ? "\(nameTextField.text?.count ?? 0)/\(maxNameLength)"
            : settingsCountText
    }

    func removeParameterRows() {
        contentStackView.arrangedSubviews
            .filter { $0 !== baseSettingsLabel }
            .forEach { $0.removeFromSuperview() }
    }

    func addParameterRows(for parameters: [PresetParameterViewModel]) {
        let rowsCount = (parameters.count + Constants.parametersPerRow - 1) / Constants.parametersPerRow

        for rowIndex in 0..<rowsCount {
            let rowStackView = UIStackView()
            rowStackView.spacing = Constants.parametersSpacing
            rowStackView.distribution = .fillEqually

            // Short rows are padded with empty views to keep the four-column grid
            for columnIndex in 0..<Constants.parametersPerRow {
                let parameter = parameters[safe: rowIndex * Constants.parametersPerRow + columnIndex]
                rowStackView.addArrangedSubview(parameter.map(PresetParameterView.init) ?? UIView())
            }

            contentStackView.addArrangedSubview(rowStackView)
        }
    }

}

/// A miniature of a camera module: the control title above its saved value
private final class PresetParameterView: UIView {

    private enum Constants {
        static let height: CGFloat = 46.0
        static let cornerRadius: CGFloat = 8.0
        static let labelsSpacing: CGFloat = 2.0
        static let valueSpacing: CGFloat = 4.0
        static let horizontalInset: CGFloat = 4.0
        static let swatchSize = CGSize(width: 8.0, height: 8.0)
        static let swatchBorderWidth: CGFloat = 1.0
        static let yieldingPriority = UILayoutPriority(999)
    }

    private let labelsStackView = UIStackView()
    private let titleLabel = UILabel()
    private let valueStackView = UIStackView()
    private let swatchView = UIView()
    private let valueLabel = UILabel()

    init(parameter: PresetParameterViewModel) {
        super.init(frame: .zero)

        setupAppearance(with: parameter)
        setupSubviews()
        setupLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupAppearance(with parameter: PresetParameterViewModel) {
        backgroundColor = UIColor.white.withAlphaComponent(0.1)
        layer.cornerRadius = Constants.cornerRadius

        isAccessibilityElement = true
        accessibilityLabel = "\(parameter.title), \(parameter.value)"

        labelsStackView.axis = .vertical
        labelsStackView.alignment = .center
        labelsStackView.spacing = Constants.labelsSpacing

        titleLabel.text = parameter.title
        titleLabel.textColor = .white
        titleLabel.font = .touchSans(weight: .bold, size: 10.0)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8

        valueStackView.alignment = .center
        valueStackView.spacing = Constants.valueSpacing

        swatchView.backgroundColor = parameter.swatchColor.map(UIColor.init(cgColor:))
        swatchView.layer.cornerRadius = Constants.swatchSize.height / 2.0
        swatchView.layer.borderWidth = Constants.swatchBorderWidth
        swatchView.layer.borderColor = UIColor.white.withAlphaComponent(0.5).cgColor
        swatchView.isHidden = parameter.swatchColor == nil

        valueLabel.text = parameter.value
        valueLabel.textColor = .white
        valueLabel.font = .touchSans(weight: .extraLight, size: 12.0)
    }

    private func setupSubviews() {
        addSubview(labelsStackView)

        labelsStackView.addArrangedSubview(titleLabel)
        labelsStackView.addArrangedSubview(valueStackView)

        valueStackView.addArrangedSubview(swatchView)
        valueStackView.addArrangedSubview(valueLabel)
    }

    private func setupLayout() {
        ezl.height(Constants.height, priority: Constants.yieldingPriority)

        labelsStackView.ezl.centerInSuperview()
        labelsStackView.ezl.leadingToSuperview(offset: Constants.horizontalInset, relation: .greaterThanOrEqual)

        swatchView.ezl.size(Constants.swatchSize, priority: Constants.yieldingPriority)
    }

}
