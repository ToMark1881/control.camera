//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryViewController.swift
//  control.camera
//

import AVFoundation
import EZLayout
import UIKit

final class LibraryViewController: BaseViewController {

    /// The gap between two pages
    static let pageInsets = UIEdgeInsets(top: 0.0, left: 0.0, bottom: 0.0, right: 12.0)

    // MARK: - Injected

    var output: LibraryViewOutput!
    var origin: LibraryOrigin?

    // MARK: - UI Elements

    private let titleStackView = UIStackView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let closeButton = UIButton(type: .system)
    private let photosLayout = UICollectionViewFlowLayout()
    private lazy var photosCollectionView = UICollectionView(frame: .zero, collectionViewLayout: photosLayout)
    private let stripLayout = LibraryStripLayout()
    private lazy var stripCollectionView = UICollectionView(frame: .zero, collectionViewLayout: stripLayout)
    private let detailsView = LibraryDetailsView()
    private let counterLabel = UILabel()
    private let shareButton = UIButton(type: .system)
    private let shareActivityIndicator = UIActivityIndicatorView(style: .medium)
    private let deleteButton = UIButton(type: .system)
    private let editButton = UIButton(type: .system)
    private let gridTitleStackView = UIStackView()
    private let gridTitleLabel = UILabel()
    private let gridSubtitleLabel = UILabel()
    private let filterButton = UIButton(type: .system)
    private let gridView = LibraryGridView()
    private let handleButton = UIButton(type: .system)
    private let handleView = UIView()
    private let messageView = LibraryMessageView()
    private let toastView = HintView()
    /// The photo on its way between the dock and the screen
    private let flyingImageView = UIImageView()

    // MARK: - Private variables

    private lazy var closePanRecognizer = UIPanGestureRecognizer(target: self, action: #selector(didPanToClose))
    private lazy var gridPanRecognizer = UIPanGestureRecognizer(target: self, action: #selector(didPanGrid))
    private var photosCount = 0
    private var selectedIndex = 0
    /// The one the user scrolls, the other follows it
    private weak var leadingScrollView: UIScrollView? {
        didSet {
            [shareButton, deleteButton, editButton].forEach({ $0.isUserInteractionEnabled = leadingScrollView == nil })
        }
    }
    /// The page size the current offsets are set for
    private var pageSize = CGSize.zero
    private var isOpened = false
    private var isClosing = false
    /// From 0, only the camera is visible, to 1
    private var presence: CGFloat = 0.0
    /// From 0, the photo with the strip, to 1, the grid
    private var gridProgress: CGFloat = 0.0
    private var gridPanStartProgress: CGFloat = 0.0
    private var isGridAnimating = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        setupSubviews()
        setupLayout()

        output.onViewDidLoad()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        updatePageSizeIfNeeded()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        animateOpening()
    }

    override func accessibilityPerformEscape() -> Bool {
        gridProgress > 0.0 ? toggleGrid() : close()
        return true
    }

}

// MARK: - LibraryViewInput
extension LibraryViewController: LibraryViewInput {

    func setup(with props: LibraryViewProps) {
        titleLabel.text = props.title
        subtitleLabel.text = props.subtitle
        counterLabel.text = props.counter

        gridSubtitleLabel.text = props.total
        filterButton.setAttributedTitle(makeFilterTitle(props.filterTitle), for: .normal)
        filterButton.accessibilityValue = props.filterTitle

        messageView.isHidden = props.message == nil
        [handleButton, shareButton, deleteButton].forEach({ $0.isHidden = props.message != nil })
        editButton.isHidden = !props.isEditAvailable
        detailsView.isHidden = props.details == nil
        props.details.map({ detailsView.setup(with: $0) })
        deleteButton.isEnabled = props.isDeleteEnabled

        shareButton.setImage(props.isSharing ? nil : UIImage(systemName: "square.and.arrow.up"), for: .normal)
        shareButton.isEnabled = !props.isSharing
        props.isSharing ? shareActivityIndicator.startAnimating() : shareActivityIndicator.stopAnimating()

        props.message.map({ messageView.setup(with: $0) })
    }

    func showPhotos(count: Int, selectedIndex: Int, isSelectedRemoved: Bool) {
        if isSelectedRemoved, count > 0, gridProgress == 0.0, !isGridAnimating, leadingScrollView == nil {
            removeSelectedPhoto(selecting: selectedIndex)
            return
        }

        let isSamePlace = count == photosCount && selectedIndex == self.selectedIndex

        photosCount = count

        // An edited photo is replaced in place: a reload would blink
        if isSamePlace {
            reconfigureItems()
            return
        }

        self.selectedIndex = selectedIndex
        leadingScrollView = nil
        stripLayout.expandedIndex = selectedIndex
        photosCollectionView.reloadData()
        stripCollectionView.reloadData()

        view.layoutIfNeeded()
        alignScrollViews()
    }

    func showGrid(with sections: [LibraryGridSectionViewProps], isScrolledToSelected: Bool) {
        gridView.show(sections)
        gridView.selectedIndex = selectedIndex

        if isScrolledToSelected {
            gridView.scrollToSelectedPhoto()
        }
    }

    func showToast(_ text: String) {
        toastView.setup(text: text, isHighlighted: true)
        toastView.layer.removeAllAnimations()
        toastView.alpha = 1.0

        UIView.animate(withDuration: Constants.fadeDuration, delay: Constants.toastDuration) {
            self.toastView.alpha = 0.0
        }

        // The editor over this screen is still closing
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.toastAnnouncementDelay) {
            UIAccessibility.post(notification: .announcement, argument: text)
        }
    }

}

// MARK: - UICollectionViewDataSource
extension LibraryViewController: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return photosCount
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: Constants.cellIdentifier, for: indexPath)
        let isPage = collectionView === photosCollectionView
        let pixelSize = isPage ? pagePixelSize : thumbnailPixelSize

        (cell as? LibraryPhotoCell)?.setup(style: isPage ? .page : .thumbnail,
                                           description: output.photoDescription(at: indexPath.item),
                                           request: { completion in
            output.requestImage(at: indexPath.item, pixelSize: pixelSize, completion: completion)
        })

        return cell
    }

}

// MARK: - UICollectionViewDelegate
extension LibraryViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard collectionView === stripCollectionView, indexPath.item != selectedIndex else { return }

        beginScrolling(stripCollectionView)
        stripCollectionView.setContentOffset(CGPoint(x: stripOffset(of: indexPath.item), y: 0.0), animated: true)
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        beginScrolling(scrollView)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView === leadingScrollView, pageSize.width > 0.0, photosCount > 0 else { return }

        let isStripLeading = scrollView === stripCollectionView
        let step = isStripLeading ? LibraryStripLayout.Constants.pitch : pageSize.width
        let position = scrollView.contentOffset.x / step
        let index = max(0, min(photosCount - 1, Int(position.rounded())))

        if isStripLeading {
            // The photos change one by one, they do not slide with the strip
            photosCollectionView.contentOffset.x = pageOffset(of: index)
        } else {
            stripCollectionView.contentOffset.x = position * LibraryStripLayout.Constants.pitch
        }

        if index != selectedIndex {
            selectedIndex = index
            output.onSelectPhoto(at: index)
        }
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate {
            endScrolling(scrollView)
        }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        endScrolling(scrollView)
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        endScrolling(scrollView)
    }

}

// MARK: - UIGestureRecognizerDelegate
extension LibraryViewController: UIGestureRecognizerDelegate {

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let panRecognizer = gestureRecognizer as? UIPanGestureRecognizer,
              panRecognizer === closePanRecognizer || panRecognizer === gridPanRecognizer else { return true }

        let velocity = panRecognizer.velocity(in: view)

        guard isOpened, !isClosing, abs(velocity.y) > abs(velocity.x) else { return false }

        if panRecognizer === closePanRecognizer {
            return velocity.y > 0.0 && gridProgress == 0.0 && !isGridAnimating
        }

        guard isGridReady else { return false }

        if gridProgress == 0.0 {
            return velocity.y < 0.0
        }

        // The grid itself scrolls first
        let isAboveGrid = panRecognizer.location(in: gridView).y < Constants.gridHandleHeight

        return velocity.y > 0.0 && (isAboveGrid || gridView.isScrolledToTop)
    }

}

// MARK: - Scrolling
private extension LibraryViewController {

    /// Enough for the page and sharp, but small while the strip runs over many photos
    var pagePixelSize: CGSize {
        guard leadingScrollView !== stripCollectionView else { return thumbnailPixelSize }

        let scale = traitCollection.displayScale
        let size = photosCollectionView.bounds.inset(by: Self.pageInsets).size

        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    var thumbnailPixelSize: CGSize {
        let side = Constants.thumbnailSide * traitCollection.displayScale

        return CGSize(width: side, height: side)
    }

    func pageOffset(of index: Int) -> CGFloat {
        return CGFloat(index) * pageSize.width
    }

    func stripOffset(of index: Int) -> CGFloat {
        return CGFloat(index) * LibraryStripLayout.Constants.pitch
    }

    func beginScrolling(_ scrollView: UIScrollView) {
        let follower = scrollView === stripCollectionView ? photosCollectionView : stripCollectionView

        leadingScrollView = scrollView
        // It can still be decelerating
        follower.setContentOffset(follower.contentOffset, animated: false)
        setExpandedIndex(nil)
    }

    func endScrolling(_ scrollView: UIScrollView) {
        guard scrollView === leadingScrollView else { return }

        leadingScrollView = nil
        alignScrollViews()
        setExpandedIndex(selectedIndex)

        if scrollView === stripCollectionView {
            // The page has only a small image so far
            photosCollectionView.reconfigureItems(at: photosCollectionView.indexPathsForVisibleItems)
        }
    }

    func alignScrollViews() {
        // A resized scroll view starts to snap to a page of its own choice.
        // Only this way of setting the offset stops it
        photosCollectionView.setContentOffset(CGPoint(x: pageOffset(of: selectedIndex), y: 0.0), animated: false)
        stripCollectionView.setContentOffset(CGPoint(x: stripOffset(of: selectedIndex), y: 0.0), animated: false)
    }

    /// The neighbour slides into the place of the removed photo
    func removeSelectedPhoto(selecting index: Int) {
        let removedIndexPath = IndexPath(item: selectedIndex, section: 0)

        photosCount -= 1
        selectedIndex = index

        UIView.animate(withDuration: Constants.removeDuration, delay: 0.0, options: .curveEaseOut) {
            self.photosCollectionView.performBatchUpdates {
                self.photosCollectionView.deleteItems(at: [removedIndexPath])
            }
            self.stripCollectionView.performBatchUpdates {
                self.stripLayout.expandedIndex = index
                self.stripCollectionView.deleteItems(at: [removedIndexPath])
            }
            self.alignScrollViews()
        } completion: { _ in
            self.reconfigureItems()
        }
    }

    func setExpandedIndex(_ index: Int?) {
        guard stripLayout.expandedIndex != index else { return }

        UIView.animate(withDuration: Constants.expandDuration,
                       delay: 0.0,
                       options: [.allowUserInteraction, .curveEaseOut]) {
            self.stripLayout.expandedIndex = index
            self.stripCollectionView.layoutIfNeeded()
        }
    }

    /// Cells prepared ahead of the visible ones have to be updated as well
    func reconfigureItems() {
        let lowerBound = max(0, selectedIndex - Constants.reconfiguredReach)
        let upperBound = min(photosCount, selectedIndex + Constants.reconfiguredReach)

        guard lowerBound < upperBound else { return }

        let indexPaths = (lowerBound..<upperBound).map({ IndexPath(item: $0, section: 0) })
        photosCollectionView.reconfigureItems(at: indexPaths)
        stripCollectionView.reconfigureItems(at: indexPaths)
    }

    /// The first layout and every later resize of the screen
    func updatePageSizeIfNeeded() {
        guard photosCollectionView.bounds.size != pageSize else { return }

        pageSize = photosCollectionView.bounds.size
        photosLayout.itemSize = pageSize
        leadingScrollView = nil

        photosCollectionView.layoutIfNeeded()
        stripCollectionView.layoutIfNeeded()
        alignScrollViews()
        reconfigureItems()
    }

}

// MARK: - Grid
private extension LibraryViewController {

    /// The days are counted later than the photos are shown
    var isGridReady: Bool {
        return !isGridAnimating && photosCount > 0 && gridView.photosCount == photosCount
    }

    /// The place of the selected photo in the strip that is not moved
    var stripThumbnailFrame: CGRect {
        let size = CGSize(width: LibraryStripLayout.Constants.selectedWidth,
                          height: LibraryStripLayout.Constants.itemSize.height)

        return CGRect(x: stripCollectionView.center.x - size.width / 2.0,
                      y: stripCollectionView.center.y - size.height / 2.0,
                      width: size.width,
                      height: size.height)
    }

    @objc func didPanGrid() {
        switch gridPanRecognizer.state {
        case .began:
            gridPanStartProgress = gridProgress
            gridPanRecognizer.setTranslation(.zero, in: view)
            beginMovingGrid()
        case .changed:
            let translation = gridPanRecognizer.translation(in: view).y

            setGridProgress(max(0.0, min(1.0, gridPanStartProgress - translation / gridView.travelDistance)))
        case .ended:
            let velocity = gridPanRecognizer.velocity(in: view).y
            let isRaised = abs(velocity) > Constants.gridVelocity ? velocity < 0.0 : gridProgress > 0.5

            finishMovingGrid(isRaised: isRaised)
        case .cancelled, .failed:
            finishMovingGrid(isRaised: gridPanStartProgress > 0.0)
        default:
            break
        }
    }

    func toggleGrid() {
        guard isGridReady else { return }

        let isRaised = gridProgress == 0.0
        beginMovingGrid()
        finishMovingGrid(isRaised: isRaised)
    }

    func lowerGrid(to index: Int) {
        guard isGridReady else { return }

        beginMovingGrid(selecting: index)
        finishMovingGrid(isRaised: false)
    }

    /// - Parameter index: nil to leave the choice to the grid when it is being lowered
    func beginMovingGrid(selecting index: Int? = nil) {
        if gridProgress == 0.0 {
            // The strip can still be decelerating
            selectPhoto(at: selectedIndex)
            gridView.isHidden = false
            gridView.layoutIfNeeded()
            gridView.selectedIndex = selectedIndex
            gridView.scrollToSelectedPhoto()
        } else {
            selectPhoto(at: index ?? gridView.indexToLower())
        }

        let stripCell = selectedStripCell
        gridView.beginMoving(image: gridView.imageView(at: selectedIndex)?.image ?? stripCell?.imageView.image,
                             stripFrame: stripThumbnailFrame)
        stripCell?.contentView.alpha = 0.0
        setGridProgress(gridProgress)
    }

    func finishMovingGrid(isRaised: Bool) {
        let duration = UIAccessibility.isReduceMotionEnabled ? 0.0 : Constants.gridDuration
        let photoViews = [titleStackView, detailsView, stripCollectionView, counterLabel, shareButton, deleteButton, editButton]
        let gridViews = [gridTitleStackView, filterButton]
        isGridAnimating = true

        // Both sets stand in the same places, so one goes before the other comes
        UIView.animate(withDuration: duration * Constants.chromeOutPart) {
            (isRaised ? photoViews : gridViews).forEach({ $0.alpha = 0.0 })
        }
        UIView.animate(withDuration: duration * (1.0 - Constants.chromeOutPart),
                       delay: duration * Constants.chromeOutPart) {
            (isRaised ? gridViews : photoViews).forEach({ $0.alpha = 1.0 })
        }
        UIView.animate(withDuration: duration, delay: 0.0, options: .curveEaseOut) {
            self.moveGrid(to: isRaised ? 1.0 : 0.0)
        } completion: { _ in
            self.isGridAnimating = false
            self.gridView.isHidden = !isRaised
            self.gridView.endMoving()
            self.stripCollectionView.visibleCells.forEach({ $0.contentView.alpha = 1.0 })

            self.photosCollectionView.accessibilityElementsHidden = isRaised
            self.handleButton.accessibilityLabel = isRaised ? LS.Library.hideAllPhotos : LS.Library.showAllPhotos
            UIAccessibility.post(notification: .screenChanged, argument: nil)
        }
    }

    func setGridProgress(_ progress: CGFloat) {
        moveGrid(to: progress)
        updateChrome()
    }

    func moveGrid(to progress: CGFloat) {
        gridProgress = progress

        gridView.setProgress(progress)
        handleButton.transform = CGAffineTransform(translationX: 0.0, y: -gridView.travelDistance * progress)
        stripCollectionView.transform = CGAffineTransform(translationX: 0.0,
                                                          y: gridView.photoTravelDistance * progress)

        let scale = 1.0 - Constants.gridPhotoShrink * progress
        photosCollectionView.transform = CGAffineTransform(scaleX: scale, y: scale)
        photosCollectionView.alpha = 1.0 - Constants.gridPhotoFade * progress
    }

    var selectedStripCell: LibraryPhotoCell? {
        return stripCollectionView.cellForItem(at: IndexPath(item: selectedIndex, section: 0)) as? LibraryPhotoCell
    }

    /// Puts the photo and the strip on it without any animation
    func selectPhoto(at index: Int) {
        let isChanged = index != selectedIndex || leadingScrollView != nil

        leadingScrollView = nil
        selectedIndex = index
        gridView.selectedIndex = index
        stripLayout.expandedIndex = index
        alignScrollViews()
        photosCollectionView.layoutIfNeeded()
        stripCollectionView.layoutIfNeeded()

        if isChanged {
            photosCollectionView.reconfigureItems(at: photosCollectionView.indexPathsForVisibleItems)
            output.onSelectPhoto(at: index)
        }
    }

}

// MARK: - Opening and closing
private extension LibraryViewController {

    func animateOpening() {
        guard !isOpened else { return }

        isOpened = true

        guard let origin = origin, photosCount > 0, !UIAccessibility.isReduceMotionEnabled else {
            UIView.animate(withDuration: Constants.fadeDuration) {
                self.setPresence(1.0)
                self.photosCollectionView.alpha = 1.0
            }
            return
        }

        let bounds = photosCollectionView.frame.inset(by: Self.pageInsets)
        showFlyingImage(origin.image, in: origin.frame)

        UIView.animate(withDuration: Constants.flightDuration, delay: 0.0, options: .curveEaseOut) {
            self.setPresence(1.0)
            self.flyingImageView.frame = AVMakeRect(aspectRatio: origin.image.size, insideRect: bounds)
        } completion: { _ in
            self.photosCollectionView.alpha = 1.0
            self.flyingImageView.isHidden = true
        }
    }

    @objc func didPanToClose() {
        let translation = closePanRecognizer.translation(in: view)
        let distance = max(0.0, translation.y)

        switch closePanRecognizer.state {
        case .changed:
            let progress = min(Constants.maximumPanProgress, distance / Constants.panDistance)
            let scale = 1.0 - Constants.panShrink * progress

            photosCollectionView.transform = CGAffineTransform(translationX: translation.x,
                                                               y: distance * Constants.panFollow)
                .scaledBy(x: scale, y: scale)
            setPresence(1.0 - progress)
        case .ended:
            let isFlick = closePanRecognizer.velocity(in: view).y > Constants.closeVelocity

            if isFlick || distance > Constants.closeDistance {
                close()
            } else {
                cancelClosing()
            }
        case .cancelled, .failed:
            cancelClosing()
        default:
            break
        }
    }

    func cancelClosing() {
        UIView.animate(withDuration: Constants.cancelDuration, delay: 0.0, options: .curveEaseOut) {
            self.photosCollectionView.transform = .identity
            self.setPresence(1.0)
        }
    }

    /// The photo flies into the dock from wherever it is at the moment
    func close() {
        guard !isClosing else { return }

        isClosing = true
        view.isUserInteractionEnabled = false

        let indexPath = IndexPath(item: selectedIndex, section: 0)
        let cell = photosCollectionView.cellForItem(at: indexPath) as? LibraryPhotoCell

        guard let origin = origin,
              let imageView = gridProgress > 0.0 ? gridView.imageView(at: selectedIndex) : cell?.imageView,
              let image = imageView.image,
              !UIAccessibility.isReduceMotionEnabled else {
            UIView.animate(withDuration: Constants.fadeDuration) {
                self.setPresence(0.0)
                self.photosCollectionView.alpha = 0.0
            } completion: { _ in
                self.output.onClosed()
            }
            return
        }

        showFlyingImage(image, in: imageView.convert(imageView.bounds, to: view))
        photosCollectionView.isHidden = true

        UIView.animate(withDuration: Constants.flightDuration, delay: 0.0, options: .curveEaseOut) {
            self.setPresence(0.0)
            self.flyingImageView.frame = origin.frame
        } completion: { _ in
            self.output.onClosed()
        }
    }

    func showFlyingImage(_ image: UIImage, in frame: CGRect) {
        flyingImageView.image = image
        flyingImageView.frame = frame
        flyingImageView.isHidden = false
    }

    /// - Parameter value: from 0, only the camera is visible, to 1. The photo is not affected.
    /// The controls disappear faster than the background
    func setPresence(_ value: CGFloat) {
        presence = value
        view.backgroundColor = UIColor.black.withAlphaComponent(value)
        updateChrome()
    }

    func updateChrome() {
        let alpha = 1.0 - min(1.0, (1.0 - presence) * Constants.chromeFadeRate)
        // One header disappears before the other one comes
        let photoHeaderAlpha = alpha * max(0.0, 1.0 - gridProgress * Constants.headerFadeRate)
        let gridHeaderAlpha = alpha * max(0.0, 1.0 - (1.0 - gridProgress) * Constants.headerFadeRate)
        let stripAlpha = alpha * max(0.0, 1.0 - gridProgress * Constants.stripFadeRate)

        [closeButton, handleButton, gridView, messageView].forEach({ $0.alpha = alpha })
        [titleStackView, detailsView].forEach({ $0.alpha = photoHeaderAlpha })
        [gridTitleStackView, filterButton].forEach({ $0.alpha = gridHeaderAlpha })
        [stripCollectionView, counterLabel, shareButton, deleteButton, editButton].forEach({ $0.alpha = stripAlpha })
    }

    func makeFilterTitle(_ value: String) -> NSAttributedString {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        paragraphStyle.lineSpacing = Constants.filterLineSpacing

        let title = NSMutableAttributedString(string: LS.Library.filter + "\n",
                                              attributes: [.font: UIFont.touchSans(weight: .bold, size: Constants.fontSize)])
        title.append(NSAttributedString(string: value,
                                        attributes: [.font: UIFont.touchSans(weight: .extraLight, size: Constants.fontSize)]))
        title.addAttributes([.foregroundColor: UIColor.white, .paragraphStyle: paragraphStyle],
                            range: NSRange(location: 0, length: title.length))

        return title
    }

}

// MARK: - Private
private extension LibraryViewController {

    enum Constants {
        static let cellIdentifier = "LibraryPhotoCell"

        static let horizontalInset: CGFloat = 18.5
        static let minimumTopOffset: CGFloat = 12.0
        static let headerHeight: CGFloat = 44.0
        static let headerSpacing: CGFloat = 3.0
        static let photoTopOffset: CGFloat = 9.0
        static let photoBottomOffset: CGFloat = -44.0
        static let detailsBottomOffset: CGFloat = -18.0
        static let detailsHeight: CGFloat = 17.0
        static let stripBottomOffset: CGFloat = -16.0
        static let bottomOffset: CGFloat = -22.0
        static let messageWidth: CGFloat = 281.0
        static let editButtonSize = CGSize(width: 120.0, height: 44.0)
        static let editFontSize: CGFloat = 14.0
        static let filterButtonSize = CGSize(width: 80.0, height: 44.0)
        static let filterButtonOffset: CGFloat = -12.0
        static let filterLineSpacing: CGFloat = 2.0
        static let gridTopOffset: CGFloat = 5.0
        static let gridHandleHeight: CGFloat = 16.0
        static let handleButtonSize = CGSize(width: 120.0, height: 44.0)
        static let handleButtonOffset: CGFloat = 14.0
        static let handleSize = CGSize(width: 36.0, height: 4.0)
        static let handleAlpha: CGFloat = 0.4

        static let fontSize: CGFloat = 12.0
        static let cornerRadius: CGFloat = 10.0
        static let borderWidth: CGFloat = 1.0
        static let borderAlpha: CGFloat = 0.2

        /// Covers the widest thumbnail for the usual proportions of a photo
        static let thumbnailSide: CGFloat = 100.0
        static let gridThumbnailSide: CGFloat = 130.0
        static let reconfiguredReach = 20

        static let toastOffset: CGFloat = -16.0
        static let toastMinimumInset: CGFloat = 8.0
        static let toastDuration: TimeInterval = 2.5
        static let toastAnnouncementDelay: TimeInterval = 0.6

        static let expandDuration: TimeInterval = 0.18
        static let removeDuration: TimeInterval = 0.26
        static let flightDuration: TimeInterval = 0.36
        static let fadeDuration: TimeInterval = 0.25
        static let cancelDuration: TimeInterval = 0.26

        static let panDistance: CGFloat = 420.0
        static let maximumPanProgress: CGFloat = 0.75
        static let panShrink: CGFloat = 0.55
        static let panFollow: CGFloat = 0.8
        static let closeDistance: CGFloat = 126.0
        static let closeVelocity: CGFloat = 600.0
        static let chromeFadeRate: CGFloat = 3.0

        static let gridDuration: TimeInterval = 0.34
        static let chromeOutPart = 0.4
        static let gridVelocity: CGFloat = 300.0
        static let gridPhotoShrink: CGFloat = 0.08
        static let gridPhotoFade: CGFloat = 0.7
        static let headerFadeRate: CGFloat = 2.5
        static let stripFadeRate: CGFloat = 4.0
    }

    func setupUI() {
        view.accessibilityViewIsModal = true

        gridTitleLabel.text = LS.Library.title
        [titleStackView, gridTitleStackView].forEach {
            $0.axis = .vertical
            $0.spacing = Constants.headerSpacing
        }
        [titleLabel, gridTitleLabel].forEach {
            $0.font = .touchSans(weight: .bold, size: Constants.fontSize)
            $0.accessibilityTraits = .header
        }
        [subtitleLabel, gridSubtitleLabel, counterLabel].forEach({
            $0.font = .touchSans(weight: .extraLight, size: Constants.fontSize)
        })
        [titleLabel, subtitleLabel, gridTitleLabel, gridSubtitleLabel, counterLabel].forEach({ $0.textColor = .white })

        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        deleteButton.setImage(UIImage(systemName: "trash"), for: .normal)
        [closeButton, filterButton, shareButton, deleteButton, editButton].forEach {
            $0.tintColor = .white
            $0.cornerRadius = Constants.cornerRadius
            $0.borderWidth = Constants.borderWidth
            $0.borderColor = UIColor.white.withAlphaComponent(Constants.borderAlpha)
        }
        closeButton.accessibilityLabel = LS.Library.close
        closeButton.addAction(UIAction { [weak self] _ in
            self?.close()
        }, for: .touchUpInside)

        shareActivityIndicator.color = .white
        shareButton.accessibilityLabel = LS.Library.share
        shareButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }

            self.output.onShareButtonTap(self.shareButton)
        }, for: .touchUpInside)

        deleteButton.accessibilityLabel = LS.Common.delete
        deleteButton.addAction(UIAction { [weak self] _ in
            self?.output.onDeleteButtonTap()
        }, for: .touchUpInside)

        editButton.setTitle(LS.Library.edit, for: .normal)
        editButton.titleLabel?.font = .touchSans(weight: .bold, size: Constants.editFontSize)
        editButton.addAction(UIAction { [weak self] _ in
            self?.output.onEditButtonTap()
        }, for: .touchUpInside)

        filterButton.titleLabel?.numberOfLines = 0
        filterButton.accessibilityLabel = LS.Library.filter
        filterButton.addAction(UIAction { [weak self] _ in
            self?.output.onFilterButtonTap()
        }, for: .touchUpInside)

        handleView.backgroundColor = UIColor.white.withAlphaComponent(Constants.handleAlpha)
        handleView.cornerRadius = Constants.handleSize.height / 2.0
        handleView.isUserInteractionEnabled = false
        handleButton.accessibilityLabel = LS.Library.showAllPhotos
        handleButton.addAction(UIAction { [weak self] _ in
            self?.toggleGrid()
        }, for: .touchUpInside)

        gridView.isHidden = true
        gridView.onSelectPhoto = { [weak self] index in
            self?.lowerGrid(to: index)
        }
        gridView.onSetupCell = { [weak self] cell, index in
            self?.setup(cell, at: index)
        }

        photosLayout.scrollDirection = .horizontal
        photosLayout.minimumLineSpacing = 0.0
        photosLayout.minimumInteritemSpacing = 0.0
        photosCollectionView.isPagingEnabled = true

        [photosCollectionView, stripCollectionView].forEach {
            $0.backgroundColor = .clear
            $0.showsHorizontalScrollIndicator = false
            $0.alwaysBounceHorizontal = true
            $0.contentInsetAdjustmentBehavior = .never
            $0.scrollsToTop = false
            $0.dataSource = self
            $0.delegate = self
            $0.register(LibraryPhotoCell.self, forCellWithReuseIdentifier: Constants.cellIdentifier)
        }

        closePanRecognizer.delegate = self
        closePanRecognizer.maximumNumberOfTouches = 1
        photosCollectionView.addGestureRecognizer(closePanRecognizer)
        photosCollectionView.panGestureRecognizer.require(toFail: closePanRecognizer)

        gridPanRecognizer.delegate = self
        gridPanRecognizer.maximumNumberOfTouches = 1
        view.addGestureRecognizer(gridPanRecognizer)
        [photosCollectionView.panGestureRecognizer,
         stripCollectionView.panGestureRecognizer,
         gridView.panGestureRecognizer].forEach({ $0.require(toFail: gridPanRecognizer) })

        toastView.alpha = 0.0

        messageView.isHidden = true
        messageView.onButtonTap = { [weak self] in
            self?.output.onMessageButtonTap()
        }

        flyingImageView.isHidden = true
        flyingImageView.contentMode = .scaleAspectFill
        flyingImageView.clipsToBounds = true
        flyingImageView.cornerRadius = Constants.cornerRadius

        // The opening starts from the bare camera
        setPresence(0.0)
        photosCollectionView.alpha = 0.0
    }

    func setup(_ cell: LibraryGridCell, at index: Int) {
        let side = Constants.gridThumbnailSide * traitCollection.displayScale

        cell.setup(with: output.photoMarks(at: index))
        cell.setup(style: .gridModule,
                   description: output.photoDescription(at: index),
                   request: { completion in
            output.requestImage(at: index, pixelSize: CGSize(width: side, height: side), completion: completion)
        })
    }

    func setupSubviews() {
        view.addSubview(photosCollectionView)
        view.addSubview(toastView)
        view.addSubview(detailsView)
        view.addSubview(gridView)
        view.addSubview(handleButton)
        handleButton.addSubview(handleView)
        view.addSubview(messageView)
        view.addSubview(gridTitleStackView)
        gridTitleStackView.addArrangedSubview(gridTitleLabel)
        gridTitleStackView.addArrangedSubview(gridSubtitleLabel)
        view.addSubview(filterButton)
        view.addSubview(titleStackView)
        titleStackView.addArrangedSubview(titleLabel)
        titleStackView.addArrangedSubview(subtitleLabel)
        view.addSubview(closeButton)
        view.addSubview(stripCollectionView)
        view.addSubview(counterLabel)
        view.addSubview(shareButton)
        shareButton.addSubview(shareActivityIndicator)
        view.addSubview(deleteButton)
        view.addSubview(editButton)
        view.addSubview(flyingImageView)
    }

    func setupLayout() {
        titleStackView.ezl.centerY(to: closeButton)
        titleStackView.ezl.leadingToSuperview(offset: Constants.horizontalInset, usingSafeArea: true)
        titleStackView.ezl.trailingToLeading(of: closeButton,
                                             offset: -Constants.horizontalInset,
                                             relation: .lessThanOrEqual)

        // Some screens have no safe area at the top
        closeButton.ezl.topToSuperview(offset: Constants.minimumTopOffset, relation: .greaterThanOrEqual)
        closeButton.ezl.topToSuperview(relation: .greaterThanOrEqual, usingSafeArea: true)
        closeButton.ezl.topToSuperview(priority: .defaultHigh, usingSafeArea: true)
        closeButton.ezl.trailingToSuperview(offset: Constants.horizontalInset, usingSafeArea: true)
        closeButton.ezl.size(CGSize(width: Constants.headerHeight, height: Constants.headerHeight))

        photosCollectionView.ezl.topToBottom(of: closeButton, offset: Constants.photoTopOffset)
        photosCollectionView.ezl.bottomToTop(of: stripCollectionView, offset: Constants.photoBottomOffset)
        photosCollectionView.ezl.leadingToSuperview(usingSafeArea: true)
        // The gap after the page is beyond the edge
        photosCollectionView.ezl.trailingToSuperview(offset: -Self.pageInsets.right, usingSafeArea: true)

        toastView.ezl.centerX(to: stripCollectionView)
        toastView.ezl.leadingToSuperview(offset: Constants.toastMinimumInset, relation: .greaterThanOrEqual)
        toastView.ezl.bottom(to: photosCollectionView, offset: Constants.toastOffset)

        detailsView.ezl.bottomToTop(of: stripCollectionView, offset: Constants.detailsBottomOffset)
        detailsView.ezl.leading(to: titleStackView)
        detailsView.ezl.trailing(to: closeButton)
        detailsView.ezl.height(Constants.detailsHeight)

        stripCollectionView.ezl.bottomToTop(of: counterLabel, offset: Constants.stripBottomOffset)
        stripCollectionView.ezl.horizontalToSuperview(usingSafeArea: true)
        stripCollectionView.ezl.height(LibraryStripLayout.Constants.itemSize.height)

        counterLabel.ezl.bottomToSuperview(offset: Constants.bottomOffset, usingSafeArea: true)
        counterLabel.ezl.centerX(to: stripCollectionView)
        counterLabel.ezl.height(Constants.headerHeight)

        shareButton.ezl.centerY(to: counterLabel)
        shareButton.ezl.leading(to: titleStackView)
        shareButton.ezl.size(CGSize(width: Constants.headerHeight, height: Constants.headerHeight))
        shareActivityIndicator.ezl.centerInSuperview()

        deleteButton.ezl.centerY(to: counterLabel)
        deleteButton.ezl.trailing(to: closeButton)
        deleteButton.ezl.size(CGSize(width: Constants.headerHeight, height: Constants.headerHeight))

        editButton.ezl.center(in: counterLabel)
        editButton.ezl.size(Constants.editButtonSize)

        gridTitleStackView.ezl.centerY(to: closeButton)
        gridTitleStackView.ezl.leading(to: titleStackView)
        gridTitleStackView.ezl.trailingToLeading(of: filterButton,
                                                 offset: -Constants.horizontalInset,
                                                 relation: .lessThanOrEqual)

        filterButton.ezl.centerY(to: closeButton)
        filterButton.ezl.trailingToLeading(of: closeButton, offset: Constants.filterButtonOffset)
        filterButton.ezl.size(Constants.filterButtonSize)

        // Its raised position, it is lowered with a transform
        gridView.ezl.topToBottom(of: closeButton, offset: Constants.gridTopOffset)
        gridView.ezl.leading(to: stripCollectionView)
        gridView.ezl.trailing(to: stripCollectionView)
        gridView.ezl.bottomToSuperview()

        // Partly under the strip, which takes the touches there
        handleButton.ezl.bottomToTop(of: stripCollectionView, offset: Constants.handleButtonOffset)
        handleButton.ezl.centerX(to: stripCollectionView)
        handleButton.ezl.size(Constants.handleButtonSize)
        handleView.ezl.centerInSuperview()
        handleView.ezl.size(Constants.handleSize)

        messageView.ezl.centerInSuperview()
        messageView.ezl.width(Constants.messageWidth)
    }

}
