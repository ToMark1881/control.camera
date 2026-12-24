//
//  PhotoLibraryService.swift
//  control.camera
//

import ImageIO
import Photos
import UIKit

struct LibraryPhoto {
    let identifier: String
    let creationDate: Date?
}

struct LibraryPhotoMarks {
    let isShotWithControl: Bool
    let isRAW: Bool
}

enum LibraryFilter {
    case all
    /// Only the photos shot with the app
    case control
}

protocol PhotoLibraryServiceOutput: AnyObject {
    /// Photos were added, edited or removed, also outside of the app
    func didChangePhotos()
}

/// Reads the photos of the user, the oldest first
protocol PhotoLibraryService: AnyObject {
    var output: PhotoLibraryServiceOutput? { get set }
    var photosCount: Int { get }
    /// A change is applied at once, without calling the output
    var filter: LibraryFilter { get set }

    /// Asks for the permission if the user was never asked.
    /// - Parameter completion: called on the main thread, at once when the user has already
    /// answered. Without the access there are no photos
    func start(completion: @escaping (_ isAccessGranted: Bool) -> Void)

    /// The app has just changed the library itself and does not wait to be told about it.
    /// The output is not called
    func refresh()

    func photo(at index: Int) -> LibraryPhoto?
    func marks(at index: Int) -> LibraryPhotoMarks
    func index(ofPhotoWith identifier: String) -> Int?
    func index(ofPhotoClosestTo date: Date) -> Int

    /// - Parameter completion: called on the main thread, not at all when the photos
    /// have changed in the meantime
    func loadDays(completion: @escaping ([PhotoDay]) -> Void)

    /// - Parameter pixelSize: the photo is scaled to fit it and is never cropped
    /// - Parameter completion: called on the main thread, possibly several times: a quick preview first
    /// - Returns: cancels the request
    func requestImage(at index: Int,
                      pixelSize: CGSize,
                      completion: @escaping (UIImage) -> Void) -> (() -> Void)

    /// The preset a photo was shot with, if the app remembers it
    func presetName(at index: Int) -> String?
    /// Reads the file of the photo without decoding it
    /// - Parameter completion: called on the main thread
    /// - Returns: cancels the request
    func loadDetails(at index: Int, completion: @escaping (PhotoDetails) -> Void) -> (() -> Void)

    /// Copies the photo, with the edits if it has any, to a temporary file. The previous copy is removed
    /// - Parameter completion: called on the main thread. The original can be in iCloud, so it can take a while
    func exportPhoto(at index: Int, completion: @escaping (Result<URL, Error>) -> Void)

    /// The photos synced from a computer or shared by others can not be deleted
    func canDeletePhoto(at index: Int) -> Bool
    /// The system asks the user to confirm it. The output is called when the photo is gone
    /// - Parameter failure: called on the main thread, not when the user has changed their mind
    func deletePhoto(at index: Int, failure: @escaping (Error) -> Void)
}

final class PhotoLibraryServiceImplementation: NSObject, PhotoLibraryService {

    private enum Constants {
        /// The edits saved by both photo appliers
        static let adjustmentPrefix = "tomark.controlcamera."
        static let exportFolder = "Shared Photo"
    }

    weak var output: PhotoLibraryServiceOutput?
    var controlPhotosStorage: ControlPhotosStorage!

    var filter = LibraryFilter.all {
        didSet {
            if filter != oldValue, fetchResult != nil {
                fetchPhotos()
            }
        }
    }

    var photosCount: Int {
        return fetchResult?.count ?? 0
    }

    /// Loads the assets lazily, so it is never turned into an array
    private var fetchResult: PHFetchResult<PHAsset>?
    private var rawFetchResult: PHFetchResult<PHAsset>?

    deinit {
        if fetchResult != nil {
            PHPhotoLibrary.shared().unregisterChangeObserver(self)
        }
    }

    func start(completion: @escaping (Bool) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)

        guard status == .notDetermined else {
            handle(status, completion: completion)
            return
        }

        PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] status in
            DispatchQueue.main.async {
                self?.handle(status, completion: completion)
            }
        }
    }

    func refresh() {
        if fetchResult != nil {
            fetchPhotos()
        }
    }

    func photo(at index: Int) -> LibraryPhoto? {
        return asset(at: index).map({ LibraryPhoto(identifier: $0.localIdentifier, creationDate: $0.creationDate) })
    }

    func marks(at index: Int) -> LibraryPhotoMarks {
        guard let asset = asset(at: index) else { return LibraryPhotoMarks(isShotWithControl: false, isRAW: false) }

        return LibraryPhotoMarks(isShotWithControl: controlPhotosStorage.identifiers.contains(asset.localIdentifier),
                                 isRAW: rawFetchResult?.contains(asset) ?? false)
    }

    func index(ofPhotoClosestTo date: Date) -> Int {
        return PhotoTimeline.closestIndex(to: date, count: photosCount, dateAt: { asset(at: $0)?.creationDate })
    }

    func loadDays(completion: @escaping ([PhotoDay]) -> Void) {
        guard let fetchResult = fetchResult else { return }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var dates: [Date?] = []
            dates.reserveCapacity(fetchResult.count)
            fetchResult.enumerateObjects({ asset, _, _ in dates.append(asset.creationDate) })
            let days = PhotoTimeline.days(of: dates)

            DispatchQueue.main.async {
                guard let self = self, self.fetchResult === fetchResult else { return }

                completion(days)
            }
        }
    }

    func index(ofPhotoWith identifier: String) -> Int? {
        guard let fetchResult = fetchResult,
              let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
            return nil
        }

        let index = fetchResult.index(of: asset)

        return index == NSNotFound ? nil : index
    }

    func requestImage(at index: Int,
                      pixelSize: CGSize,
                      completion: @escaping (UIImage) -> Void) -> (() -> Void) {
        guard let asset = asset(at: index) else { return {} }

        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        // The original can be in iCloud only
        options.isNetworkAccessAllowed = true

        let requestID = PHImageManager.default().requestImage(for: asset,
                                                              targetSize: pixelSize,
                                                              contentMode: .aspectFit,
                                                              options: options) { image, info in
            if let error = info?[PHImageErrorKey] as? Error {
                Logger.shared.log(error, descriptions: "PhotoLibraryService: cannot load the photo")
            }

            guard let image = image else { return }

            completion(image)
        }

        return {
            PHImageManager.default().cancelImageRequest(requestID)
        }
    }

    func presetName(at index: Int) -> String? {
        return asset(at: index).flatMap({ controlPhotosStorage.presetName(ofPhotoWith: $0.localIdentifier) })
    }

    func loadDetails(at index: Int, completion: @escaping (PhotoDetails) -> Void) -> (() -> Void) {
        guard let asset = asset(at: index) else { return {} }

        let isRAW = marks(at: index).isRAW
        var details = PhotoDetails(size: CGSize(width: asset.pixelWidth, height: asset.pixelHeight), isRAW: isRAW)
        // Not worth downloading the original
        let options = PHContentEditingInputRequestOptions()
        options.isNetworkAccessAllowed = false
        // An edited RAW is described by its own file, not by the JPEG that shows the edit
        options.canHandleAdjustmentData = { _ in isRAW }

        let requestID = asset.requestContentEditingInput(with: options) { input, _ in
            DispatchQueue.global(qos: .userInitiated).async {
                // The file can be read while the input is alive
                if let url = input?.fullSizeImageURL,
                   let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                   let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] {
                    details.read(properties, type: CGImageSourceGetType(source) as String?)
                    details.fileSize = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize
                }

                let result = details
                DispatchQueue.main.async {
                    completion(result)
                }
            }
        }

        return {
            asset.cancelContentEditingInputRequest(requestID)
        }
    }

    func exportPhoto(at index: Int, completion: @escaping (Result<URL, Error>) -> Void) {
        guard let asset = asset(at: index) else { return }

        DispatchQueue.global(qos: .userInitiated).async {
            let finish: (Result<URL, Error>) -> Void = { result in
                DispatchQueue.main.async {
                    completion(result)
                }
            }

            let resources = PHAssetResource.assetResources(for: asset)

            guard let original = resources.first(where: { $0.type == .photo }) else {
                finish(.failure(CocoaError(.fileNoSuchFile)))
                return
            }

            let resource = resources.first(where: { $0.type == .fullSizePhoto }) ?? original
            // An edited photo is always called FullSizeRender
            let name = (original.originalFilename as NSString).deletingPathExtension
            let pathExtension = (resource.originalFilename as NSString).pathExtension
            let exportFolder = FileManager.default.temporaryDirectory.appendingPathComponent(Constants.exportFolder)
            let folder = exportFolder.appendingPathComponent(UUID().uuidString)
            let url = folder.appendingPathComponent(name).appendingPathExtension(pathExtension)

            do {
                try? FileManager.default.removeItem(at: exportFolder)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            } catch {
                finish(.failure(error))
                return
            }

            let options = PHAssetResourceRequestOptions()
            options.isNetworkAccessAllowed = true

            PHAssetResourceManager.default().writeData(for: resource, toFile: url, options: options) { error in
                finish(error.map({ .failure($0) }) ?? .success(url))
            }
        }
    }

    func canDeletePhoto(at index: Int) -> Bool {
        return asset(at: index)?.canPerform(.delete) ?? false
    }

    func deletePhoto(at index: Int, failure: @escaping (Error) -> Void) {
        guard let asset = asset(at: index) else { return }

        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets([asset] as NSArray)
        }, completionHandler: { _, error in
            guard let error = error, (error as? PHPhotosError)?.code != .userCancelled else { return }

            DispatchQueue.main.async {
                failure(error)
            }
        })
    }

}

// MARK: - PHPhotoLibraryChangeObserver
extension PhotoLibraryServiceImplementation: PHPhotoLibraryChangeObserver {

    func photoLibraryDidChange(_ changeInstance: PHChange) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            if let rawFetchResult = self.rawFetchResult,
               let details = changeInstance.changeDetails(for: rawFetchResult) {
                self.rawFetchResult = details.fetchResultAfterChanges
            }

            guard let fetchResult = self.fetchResult,
                  let details = changeInstance.changeDetails(for: fetchResult) else { return }

            self.fetchResult = details.fetchResultAfterChanges
            self.output?.didChangePhotos()
        }
    }

}

// MARK: - Private
private extension PhotoLibraryServiceImplementation {

    func handle(_ status: PHAuthorizationStatus, completion: (Bool) -> Void) {
        let isAccessGranted = status == .authorized || status == .limited

        if isAccessGranted {
            rawFetchResult = PHAssetCollection.fetchAssetCollections(with: .smartAlbum,
                                                                     subtype: .smartAlbumRAW,
                                                                     options: nil)
                .firstObject
                .map({ PHAsset.fetchAssets(in: $0, options: nil) })
            fetchPhotos()
            restoreControlPhotosIfNeeded()
        }

        completion(isAccessGranted)
    }

    func fetchPhotos() {
        let isObserving = fetchResult != nil
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]

        if filter == .control {
            options.predicate = NSPredicate(format: "localIdentifier IN %@", controlPhotosStorage.identifiers)
        }

        fetchResult = PHAsset.fetchAssets(with: .image, options: options)

        if !isObserving {
            PHPhotoLibrary.shared().register(self)
        }
    }

    /// The photos shot before the app began to remember them are found by the edits it made.
    /// A photo saved without any edit can not be told from the others
    func restoreControlPhotosIfNeeded() {
        guard controlPhotosStorage.needsRestoring, let fetchResult = fetchResult else { return }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            var identifiers = Set<String>()
            fetchResult.enumerateObjects({ asset, _, _ in
                if asset.adjustmentFormatIdentifier?.hasPrefix(Constants.adjustmentPrefix) == true {
                    identifiers.insert(asset.localIdentifier)
                }
            })

            DispatchQueue.main.async {
                guard let self = self else { return }

                self.controlPhotosStorage.finishRestoring(with: identifiers)

                if self.filter == .control {
                    self.fetchPhotos()
                }

                self.output?.didChangePhotos()
            }
        }
    }

    func asset(at index: Int) -> PHAsset? {
        guard let fetchResult = fetchResult, (0..<fetchResult.count).contains(index) else { return nil }

        return fetchResult.object(at: index)
    }

}
