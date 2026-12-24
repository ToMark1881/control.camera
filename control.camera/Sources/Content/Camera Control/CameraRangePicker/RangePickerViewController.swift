//
//  RangePickerViewController.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 25.02.2024.
//

import EZLayout
import UIKit

protocol RangePickerDelegate: AnyObject {
    func rangePickerView(_ rangePicker: RangePickerViewController, didSelectRow row: Int)
    func rangePickerView(_ rangePicker: RangePickerViewController, willSelectRow row: Int)
}

protocol RangePickerDataSource: AnyObject {
    func rangePickerView(numbersOfRowsForRangePicker rangePicker: RangePickerViewController) -> Int
    func rangePickerView(_ rangePicker: RangePickerViewController, titleForRow row: Int) -> String?
    func rangePickerView(_ rangePicker: RangePickerViewController, heightForRow row: Int) -> CGFloat
}

class RangePickerViewController: BaseViewController {
    
    private enum Constants {
        static let valueFontSize: CGFloat = 16.0
        static let valueMinimumScaleFactor: CGFloat = 0.6

        /// The lines of the drum are closer than the rows of the old picker:
        /// one line has to stay exactly under the finger
        static let minimumLineSpacing: CGFloat = 8.0
        static let lineSpacing: CGFloat = 13.0
        /// A few big steps, like Form or Lens
        static let coarseElementHeight: CGFloat = 50.0
        static let coarseLineSpacing: CGFloat = 20.0
    }
    
    // MARK: - UI Elements
    
    let valueLabel = UILabel()

    // MARK: - Private variables
    
    private lazy var panGestureRecognizer = UIPanGestureRecognizer(target: self, action: #selector(didChangePan))
    
    private var preselectedRow: Int?
    private var defaultValue: String?
    private var isDefaultValuePresented = false
    private var isEnabled = true
    private var isValueHighlighted = false

    private var rowsCount: Int {
        return dataSource.rangePickerView(numbersOfRowsForRangePicker: self)
    }

    /// The row of the default value. "A 1/250" is the row "1/250"
    private var defaultRow: Int? {
        guard let title = defaultValue?.components(separatedBy: " ").last else { return nil }

        return (0..<rowsCount).first(where: { dataSource.rangePickerView(self, titleForRow: $0) == title })
    }

    /// Where the scale starts from while the default value is presented
    private var startRow: Int {
        return defaultRow ?? preselectedRow ?? 0
    }
    
    // MARK: - Public

    weak var delegate: RangePickerDelegate?
    weak var dataSource: RangePickerDataSource!

    /// Shows the rows while they change. Has to be set before the view loads
    var drumView: ControlDrumView!

    /// The title of the control, for VoiceOver
    weak var titleLabel: UILabel?

    /// Inverts the pan direction, so values can be changed with
    /// an upward swipe when there is no room below the control
    var isPanDirectionInverted = false {
        didSet {
            drumView.isDirectionInverted = isPanDirectionInverted
        }
    }
    
    override func loadView() {
        view = RangePickerAccessibleView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
        setupSubviews()
        setupLayout()
        reloadData()
    }
    
    public func reloadData() {
        let elementHeight = dataSource.rangePickerView(self, heightForRow: 0)

        drumView.rowsCount = rowsCount
        drumView.markedRow = preselectedRow ?? defaultRow
        drumView.lineSpacing = elementHeight >= Constants.coarseElementHeight
            ? Constants.coarseLineSpacing
            : min(max(elementHeight, Constants.minimumLineSpacing), Constants.lineSpacing)

        updateValue()
    }
    
    func preselectRow(at index: Range<Int>.Index) {
        preselectedRow = index
    }
    
    /// Shows the row that was set outside of the picker, the delegate is not called
    func selectRow(at index: Range<Int>.Index) {
        drumView.select(row: index)
        updateValue()
    }
    
    /// The default value takes the place of the selected row while it is presented
    func setDefaultValue(_ value: String, isPresented: Bool) {
        defaultValue = value
        isDefaultValuePresented = isPresented
        reloadData()

        if isPresented {
            drumView.rollBack(to: startRow)
        }
    }

    func updateDefaultValue(_ value: String) {
        defaultValue = value
        updateValue()
    }
    
    func setEnabled(_ isEnabled: Bool) {
        self.isEnabled = isEnabled
        updateValueColor()
        view.isUserInteractionEnabled = isEnabled
    }

    func setValueHighlighted(_ isHighlighted: Bool) {
        isValueHighlighted = isHighlighted
        updateValueColor()
    }

    /// The double tap of the control, for VoiceOver
    func setAccessibleReset(_ action: @escaping () -> Void) {
        view.accessibilityCustomActions = [UIAccessibilityCustomAction(name: LS.Common.reset) { [weak self] _ in
            guard let self = self, self.isInteractive else { return false }

            action()
            return true
        }]
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // The pager delays the touches: a quick flick can be over already
        guard panGestureRecognizer.state == .possible else { return }

        prepareDrum()
        drumView.touchDown()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        drumView.touchUp()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        drumView.touchUp()
    }
    
}

extension RangePickerViewController: UIGestureRecognizerDelegate {

    /// A horizontal swipe turns the page of the controls
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        let velocity = panGestureRecognizer.velocity(in: view)

        return abs(velocity.y) >= abs(velocity.x)
    }

}

private extension RangePickerViewController {

    /// The controls can not be turned while they are being arranged
    var isInteractive: Bool {
        return view.isUserInteractionEnabled && view.superview?.isUserInteractionEnabled != false
    }

    /// VoiceOver turns the control by one row
    func step(by offset: Int) {
        guard isInteractive else { return }

        prepareDrum()

        let row = drumView.row + offset

        guard (0..<rowsCount).contains(row) else { return }

        drumView.select(row: row)
        didChangeRow(row)
        delegate?.rangePickerView(self, didSelectRow: row)
    }
    
    func setupUI() {
        if let accessibleView = view as? RangePickerAccessibleView {
            accessibleView.titleLabel = titleLabel
            accessibleView.valueLabel = valueLabel
            accessibleView.onStep = { [weak self] offset in
                self?.step(by: offset)
            }
        }

        valueLabel.font = .touchSans(weight: .regular, size: Constants.valueFontSize)
        valueLabel.textColor = .white
        valueLabel.textAlignment = .center
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = Constants.valueMinimumScaleFactor
        
        panGestureRecognizer.maximumNumberOfTouches = 1
        // The end of the touch releases the drum
        panGestureRecognizer.cancelsTouchesInView = false
        panGestureRecognizer.delegate = self
        view.addGestureRecognizer(panGestureRecognizer)

        drumView.onRowChange = { [weak self] row in
            self?.didChangeRow(row)
        }
        drumView.onSelectionEnd = { [weak self] in
            guard let self = self else { return }

            self.delegate?.rangePickerView(self, didSelectRow: self.drumView.row)
        }
    }
    
    func setupSubviews() {
        view.addSubview(valueLabel)
    }
    
    func setupLayout() {
        valueLabel.ezl.top(to: view, view.centerYAnchor, offset: BaseSwitchControlViewController.centerSpacing)
        valueLabel.ezl.centerXToSuperview()
        valueLabel.ezl.leadingToSuperview(relation: .greaterThanOrEqual)
    }

    func updateValue() {
        let value = isDefaultValuePresented
            ? defaultValue
            : dataSource.rangePickerView(self, titleForRow: drumView.row)

        valueLabel.text = value
        drumView.setCallout(value: value)
    }

    func updateValueColor() {
        valueLabel.textColor = isEnabled ? (isValueHighlighted ? UIColor.Control.yellow : .white) : .gray
    }

    /// The scale starts from the value that the camera has set itself
    func prepareDrum() {
        TapticEngineGenerator.prepareTick()

        if isDefaultValuePresented, !drumView.isActive {
            drumView.select(row: startRow)
        }
    }

    func didChangeRow(_ row: Int) {
        TapticEngineGenerator.generateTick()
        isDefaultValuePresented = false
        updateValue()
        delegate?.rangePickerView(self, willSelectRow: row)
    }
    
    @objc func didChangePan(_ sender: UIPanGestureRecognizer) {
        let translation = sender.translation(in: view).y
        
        switch sender.state {
        case .began:
            prepareDrum()
            drumView.beginDrag(with: translation)
        case .changed:
            drumView.drag(to: translation)
        case .ended:
            drumView.endDrag(with: sender.velocity(in: view).y)
        case .cancelled, .failed:
            drumView.endDrag(with: 0.0)
        default:
            break
        }
    }
    
}
