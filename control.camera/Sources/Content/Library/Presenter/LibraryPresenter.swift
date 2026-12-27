//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryPresenter.swift
//  control.camera
//

import UIKit

final class LibraryPresenter: BasePresenter {

    // MARK: - Injected

    weak var view: LibraryViewInput!
    var router: LibraryRouterInput!
    var photoLibraryService: PhotoLibraryService!

    weak var moduleOutput: LibraryModuleOutput?

    // MARK: - Private variables

    private var selectedIndex = 0
    /// The index of a photo changes when the library does, the identifier stays
    private var selectedPhoto: LibraryPhoto?
    /// The photo being prepared for the share sheet
    private var sharedIdentifier: String?
    private var photosCount = 0
    private var hasShownControlPhoto = false
    private var hasFailed = false
    private var selectedDetails: PhotoDetails?
    private var detailsWorkItem: DispatchWorkItem?
    private var cancelDetailsRequest: (() -> Void)?

    private enum Constants {
        /// The photos that run by under the finger are not read
        static let detailsDelay: TimeInterval = 0.12
    }

    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("dMMMyyyy")
        return formatter
    }()

    private lazy var shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("dMMM")
        return formatter
    }()

    /// 12 or 24 hours, as set on the device
    private lazy var timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("jmm")
        return formatter
    }()

}

// MARK: - LibraryViewOutput
extension LibraryPresenter: LibraryViewOutput {

    func onViewDidLoad() {
        photoLibraryService.start { [weak self] isAccessGranted in
            guard let self = self else { return }

            guard isAccessGranted else {
                self.view.setup(with: self.makeNoAccessProps())
                return
            }

            self.showPhotos(selecting: self.photoLibraryService.photosCount - 1)
        }
    }

    func onSelectPhoto(at index: Int) {
        guard let photo = photoLibraryService.photo(at: index) else { return }

        // The user has moved on to another photo without waiting
        if photo.identifier != selectedPhoto?.identifier {
            sharedIdentifier = nil
            selectedDetails = nil
        }

        selectedIndex = index
        selectedPhoto = photo
        hasShownControlPhoto = hasShownControlPhoto || photoMarks(at: index).isShotWithControl
        view.setup(with: makeProps(for: photo))
        loadDetails(of: photo)
    }

    func requestImage(at index: Int,
                      pixelSize: CGSize,
                      completion: @escaping (UIImage) -> Void) -> (() -> Void) {
        return photoLibraryService.requestImage(at: index, pixelSize: pixelSize, completion: completion)
    }

    func photoDescription(at index: Int) -> String? {
        guard let photo = photoLibraryService.photo(at: index) else { return nil }

        let marks = photoMarks(at: index)

        return [LS.Library.photo,
                dateText(of: photo),
                timeText(of: photo),
                marks.isShotWithControl ? LS.Library.shotWithControlInline : nil,
                marks.isRAW ? "RAW" : nil].compactMap({ $0 }).joined(separator: ", ")
    }

    func photoMarks(at index: Int) -> LibraryPhotoMarks {
        return photoLibraryService.marks(at: index)
    }

    func onFilterButtonTap() {
        photoLibraryService.filter = photoLibraryService.filter == .all ? .control : .all
        showPhotos(selecting: indexOfSelectedPhoto() ?? 0, isFilterChanged: true)
    }

    func onShareButtonTap(_ button: UIView) {
        guard sharedIdentifier == nil, let photo = selectedPhoto else { return }

        sharedIdentifier = photo.identifier
        view.setup(with: makeProps(for: photo))

        photoLibraryService.exportPhoto(at: selectedIndex) { [weak self, weak button] result in
            guard let self = self, self.sharedIdentifier == photo.identifier else { return }

            self.sharedIdentifier = nil
            self.view.setup(with: self.makeProps(for: photo))

            switch result {
            case .success(let url):
                self.router.presentShareSheet(for: url, from: button)
            case .failure(let error):
                self.hasFailed = true
                Logger.shared.log(error, descriptions: "LibraryPresenter: cannot export the photo")
                AlertController.alert(LS.Library.shareFailed, message: LS.Common.checkConnection)
            }
        }
    }

    func onDeleteButtonTap() {
        photoLibraryService.deletePhoto(at: selectedIndex) { [weak self] error in
            self?.hasFailed = true
            Logger.shared.log(error, descriptions: "LibraryPresenter: cannot delete the photo")
            AlertController.alert(LS.Library.deleteFailed, message: LS.Library.tryAgain)
        }
    }

    func onEditButtonTap() {
        guard let photo = selectedPhoto else { return }

        router.presentPhotoEditor(forPhotoWith: photo.identifier, moduleOutput: self)
    }

    func onMessageButtonTap() {
        router.openApplicationSettings()
    }

    func onClosed() {
        let isGoodVisit = hasShownControlPhoto && !hasFailed

        router.dismiss { [moduleOutput] in
            moduleOutput?.didCloseLibrary(isGoodVisit: isGoodVisit)
        }
    }

}

// MARK: - LibraryModuleInput
extension LibraryPresenter: LibraryModuleInput {

}

// MARK: - PhotoEditorModuleOutput
extension LibraryPresenter: PhotoEditorModuleOutput {

    func didSavePhoto(with identifier: String, isCopy: Bool) {
        photoLibraryService.refresh()
        showPhotos(selecting: photoLibraryService.index(ofPhotoWith: identifier) ?? selectedIndex)
        view.showToast(isCopy ? LS.Library.savedCopy : LS.Library.replaced)
    }

}

// MARK: - LibraryRouterOutput
extension LibraryPresenter: LibraryRouterOutput {

}

// MARK: - PhotoLibraryServiceOutput
extension LibraryPresenter: PhotoLibraryServiceOutput {

    func didChangePhotos() {
        // There is no way to change the filter without photos on the screen
        if photoLibraryService.photosCount == 0, photoLibraryService.filter != .all {
            photoLibraryService.filter = .all
            showPhotos(selecting: indexOfSelectedPhoto() ?? 0)
            return
        }

        let index = selectedPhoto.flatMap({ photoLibraryService.index(ofPhotoWith: $0.identifier) })

        // A removed photo gives its place to the newer neighbour
        showPhotos(selecting: index ?? selectedIndex,
                   isSelectedRemoved: index == nil && photoLibraryService.photosCount == photosCount - 1)
    }

}

// MARK: - Private
private extension LibraryPresenter {

    /// The closest one by the date when the filter hides the selected photo
    func indexOfSelectedPhoto() -> Int? {
        return selectedPhoto.flatMap { photo in
            photoLibraryService.index(ofPhotoWith: photo.identifier)
                ?? photo.creationDate.map({ photoLibraryService.index(ofPhotoClosestTo: $0) })
        }
    }

    func showPhotos(selecting index: Int, isFilterChanged: Bool = false, isSelectedRemoved: Bool = false) {
        let count = photoLibraryService.photosCount
        let index = max(0, min(count - 1, index))

        photosCount = count
        view.showPhotos(count: count, selectedIndex: index, isSelectedRemoved: isSelectedRemoved)

        if count > 0 {
            onSelectPhoto(at: index)
        } else {
            view.setup(with: makeEmptyProps())
        }

        photoLibraryService.loadDays { [weak self] days in
            guard let self = self else { return }

            self.view.showGrid(with: days.map({ LibraryGridSectionViewProps(title: self.title(of: $0), count: $0.count) }),
                               isScrolledToSelected: isFilterChanged)
        }
    }

    /// Also after a change of the same photo: the app saves its edit a moment after the photo
    func loadDetails(of photo: LibraryPhoto) {
        detailsWorkItem?.cancel()
        cancelDetailsRequest?()
        cancelDetailsRequest = nil

        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }

            self.cancelDetailsRequest = self.photoLibraryService.loadDetails(at: self.selectedIndex) { [weak self] details in
                guard let self = self, self.selectedPhoto?.identifier == photo.identifier else { return }

                self.selectedDetails = details
                self.view.setup(with: self.makeProps(for: photo))
            }
        }

        detailsWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.detailsDelay, execute: workItem)
    }

    func title(of day: PhotoDay) -> String {
        guard let date = day.date else { return LS.Library.noDate }

        let calendar = Calendar.current

        if calendar.isDateInToday(date) {
            return LS.Library.today
        } else if calendar.isDateInYesterday(date) {
            return LS.Library.yesterday
        }

        let isThisYear = calendar.isDate(date, equalTo: Date(), toGranularity: .year)

        return (isThisYear ? shortDateFormatter : dateFormatter).string(from: date)
    }

    func makeProps(for photo: LibraryPhoto) -> LibraryViewProps {
        let counter = LS.Library.counter(number: selectedIndex + 1, count: photoLibraryService.photosCount)
        let isEditAvailable = FeatureFlags.isPhotoEditorEnabled
        let subtitle = [timeText(of: photo), isEditAvailable ? counter : ""].filter({ !$0.isEmpty })

        return LibraryViewProps(title: dateText(of: photo),
                                subtitle: subtitle.joined(separator: " · "),
                                counter: isEditAvailable ? nil : counter,
                                total: totalText(),
                                filterTitle: filterTitle(),
                                details: makeDetailsProps(),
                                isSharing: sharedIdentifier != nil,
                                isDeleteEnabled: photoLibraryService.canDeletePhoto(at: selectedIndex),
                                isEditAvailable: isEditAvailable,
                                message: nil)
    }

    func makeDetailsProps() -> LibraryDetailsViewProps {
        let isShotWithControl = photoMarks(at: selectedIndex).isShotWithControl
        let source = isShotWithControl
            ? photoLibraryService.presetName(at: selectedIndex)
            : selectedDetails?.cameraName
        let details = isShotWithControl ? selectedDetails?.shotDescription : selectedDetails?.fileDescription
        let description = [isShotWithControl ? LS.Library.shotWithControl : nil, source, details]

        return LibraryDetailsViewProps(isShotWithControl: isShotWithControl,
                                       source: source,
                                       details: details,
                                       description: description.compactMap({ $0 }).joined(separator: ", "))
    }

    func makeEmptyProps() -> LibraryViewProps {
        let isFiltered = photoLibraryService.filter == .control

        return LibraryViewProps(title: LS.Library.title,
                                subtitle: totalText(),
                                counter: nil,
                                total: totalText(),
                                filterTitle: filterTitle(),
                                details: nil,
                                isSharing: false,
                                isDeleteEnabled: false,
                                isEditAvailable: false,
                                message: LibraryMessageViewProps(title: isFiltered ? LS.Library.emptyControlTitle : LS.Library.emptyTitle,
                                                                 text: LS.Library.emptyText,
                                                                 buttonTitle: nil))
    }

    func makeNoAccessProps() -> LibraryViewProps {
        return LibraryViewProps(title: LS.Library.title,
                                subtitle: LS.Library.noAccess,
                                counter: nil,
                                total: "",
                                filterTitle: filterTitle(),
                                details: nil,
                                isSharing: false,
                                isDeleteEnabled: false,
                                isEditAvailable: false,
                                message: LibraryMessageViewProps(title: LS.Library.noAccessTitle,
                                                                 text: LS.Library.noAccessText,
                                                                 buttonTitle: LS.Library.openSettings))
    }

    func totalText() -> String {
        let count = photoLibraryService.photosCount

        switch photoLibraryService.filter {
        case .all:
            return LS.Library.photosCount(count: count)
        case .control:
            return LS.Library.controlPhotosCount(count: count)
        }
    }

    func filterTitle() -> String {
        return photoLibraryService.filter == .all ? LS.Library.filterAll : "Control"
    }

    func dateText(of photo: LibraryPhoto) -> String {
        return photo.creationDate.map({ dateFormatter.string(from: $0) }) ?? LS.Library.noDate
    }

    func timeText(of photo: LibraryPhoto) -> String {
        return photo.creationDate.map({ timeFormatter.string(from: $0) }) ?? ""
    }

}
