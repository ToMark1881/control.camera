//
//  LastPhotoService.swift
//  control.camera
//

import Photos
import UIKit

protocol LastPhotoServiceOutput: AnyObject {
    /// - Parameter image: nil when the library is empty or can not be read
    func didUpdateLastPhoto(_ image: UIImage?)
}

/// Keeps a thumbnail of the newest photo of the library up to date
protocol LastPhotoService: AnyObject {
    var output: LastPhotoServiceOutput? { get set }

    func start()
}

final class LastPhotoServiceImplementation: NSObject, LastPhotoService {

    private enum Constants {
        static let thumbnailSize = CGSize(width: 240.0, height: 240.0)
    }

    weak var output: LastPhotoServiceOutput?

    private var isObserving = false

    deinit {
        if isObserving {
            PHPhotoLibrary.shared().unregisterChangeObserver(self)
        }
    }

    func start() {
        // Reading needs more than the add-only access. The permission is
        // asked for in the onboarding, never from here
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)

        guard status == .authorized || status == .limited else {
            output?.didUpdateLastPhoto(nil)
            return
        }

        if !isObserving {
            PHPhotoLibrary.shared().register(self)
            isObserving = true
        }

        reload()
    }

    private func reload() {
        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        fetchOptions.fetchLimit = 1

        guard let asset = PHAsset.fetchAssets(with: .image, options: fetchOptions).firstObject else {
            output?.didUpdateLastPhoto(nil)
            return
        }

        let requestOptions = PHImageRequestOptions()
        requestOptions.deliveryMode = .opportunistic
        requestOptions.resizeMode = .fast

        // Called on the main thread, possibly twice: a quick preview first
        PHImageManager.default().requestImage(for: asset,
                                              targetSize: Constants.thumbnailSize,
                                              contentMode: .aspectFill,
                                              options: requestOptions) { [weak self] image, _ in
            guard let image = image else { return }

            self?.output?.didUpdateLastPhoto(image)
        }
    }

}

extension LastPhotoServiceImplementation: PHPhotoLibraryChangeObserver {

    func photoLibraryDidChange(_ changeInstance: PHChange) {
        DispatchQueue.main.async { [weak self] in
            self?.reload()
        }
    }

}
