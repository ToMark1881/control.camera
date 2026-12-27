//
//  PhotoEditingInputService.swift
//  control.camera
//

import Photos
import UIKit
import UniformTypeIdentifiers

/// A photo of the library ready to be edited
struct PhotoEditingInput {
    let photoIdentifier: String
    /// What Photos needs to accept the edit
    let contentEditingInput: PHContentEditingInput
    /// The original when the app can read its look or was asked for it, otherwise the photo as it looks now
    let data: Data
    let adjustmentData: PHAdjustmentData?
    let isLivePhoto: Bool
    let isShotWithControl: Bool
    /// The look of another app is already in the pixels
    let isEditedElsewhere: Bool
    /// The look of another app was left out
    let isFromOriginal: Bool
    let isFromSharedAlbum: Bool
    /// The app may ask to change the photo itself
    let isEditable: Bool
}

protocol PhotoEditingInputService: AnyObject {
    /// - Parameter completion: called on the main thread, possibly several times: a quick preview first
    func requestImage(ofPhotoWith identifier: String, pixelSize: CGSize, completion: @escaping (UIImage) -> Void)

    /// A small copy is enough to begin with: the photo has no look yet and is not RAW
    func canEditReducedCopy(ofPhotoWith identifier: String) -> Bool

    /// - Parameter fromOriginal: leaves out the look that the app can not read
    /// - Parameter progress: called on the main thread while the original comes from iCloud, 0...1
    /// - Parameter completion: called on the main thread, not at all after a cancel
    /// - Returns: cancels the request
    func loadInput(ofPhotoWith identifier: String,
                   fromOriginal: Bool,
                   progress: @escaping (Double) -> Void,
                   completion: @escaping (Result<PhotoEditingInput, Error>) -> Void) -> (() -> Void)
}

final class PhotoEditingInputServiceImplementation: PhotoEditingInputService {

    // MARK: - Injected

    var controlPhotosStorage: ControlPhotosStorage!

    func requestImage(ofPhotoWith identifier: String, pixelSize: CGSize, completion: @escaping (UIImage) -> Void) {
        guard let asset = asset(with: identifier) else { return }

        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast

        PHImageManager.default().requestImage(for: asset,
                                              targetSize: pixelSize,
                                              contentMode: .aspectFit,
                                              options: options) { image, _ in
            image.map(completion)
        }
    }

    func canEditReducedCopy(ofPhotoWith identifier: String) -> Bool {
        guard let asset = asset(with: identifier), !asset.hasAdjustments else { return false }

        return !PHAssetResource.assetResources(for: asset).contains(where: {
            UTType($0.uniformTypeIdentifier)?.conforms(to: .rawImage) ?? false
        })
    }

    func loadInput(ofPhotoWith identifier: String,
                   fromOriginal: Bool,
                   progress: @escaping (Double) -> Void,
                   completion: @escaping (Result<PhotoEditingInput, Error>) -> Void) -> (() -> Void) {
        guard let asset = asset(with: identifier) else {
            completion(.failure(CocoaError(.fileNoSuchFile)))
            return {}
        }

        let isShotWithControl = controlPhotosStorage.identifiers.contains(identifier)
        let options = PHContentEditingInputRequestOptions()
        options.isNetworkAccessAllowed = true
        // Photos gives the original to the app that can repeat its look
        options.canHandleAdjustmentData = { fromOriginal || PhotoAdjustment.canRead($0) }
        options.progressHandler = { value, _ in
            DispatchQueue.main.async {
                progress(value)
            }
        }

        let requestID = asset.requestContentEditingInput(with: options) { input, info in
            guard info[PHContentEditingInputCancelledKey] as? Bool != true else { return }

            DispatchQueue.global(qos: .userInitiated).async {
                let result = Result<PhotoEditingInput, Error> {
                    // The file can be read while the input is alive
                    guard let input = input, let url = input.fullSizeImageURL else {
                        throw info[PHContentEditingInputErrorKey] as? Error ?? CocoaError(.fileReadUnknown)
                    }

                    let adjustmentData = input.adjustmentData.flatMap({ PhotoAdjustment.canRead($0) ? $0 : nil })

                    return PhotoEditingInput(photoIdentifier: identifier,
                                             contentEditingInput: input,
                                             data: try Data(contentsOf: url),
                                             adjustmentData: adjustmentData,
                                             isLivePhoto: asset.mediaSubtypes.contains(.photoLive),
                                             isShotWithControl: isShotWithControl,
                                             isEditedElsewhere: asset.hasAdjustments && adjustmentData == nil && !fromOriginal,
                                             isFromOriginal: fromOriginal,
                                             isFromSharedAlbum: asset.sourceType == .typeCloudShared,
                                             isEditable: asset.canPerform(.content))
                }

                DispatchQueue.main.async {
                    completion(result)
                }
            }
        }

        return {
            asset.cancelContentEditingInputRequest(requestID)
        }
    }

    private func asset(with identifier: String) -> PHAsset? {
        return PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject
    }

}
