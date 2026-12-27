//
//  PhotoSavingService.swift
//  control.camera
//

import Photos
import UniformTypeIdentifiers

enum PhotoSaveDestination: Equatable {
    /// A new photo in the format of this one. Its edit can be changed later
    case copy
    /// A new finished photo without the RAW behind it
    case convertedCopy(UTType)
    /// The same photo. Photos keeps its original, so the edit can be reverted
    case replacement
}

/// Puts the edit of the editor into the library
protocol PhotoSavingService: AnyObject {
    /// - Parameter completion: called on the main thread with the identifier of the photo to show.
    /// CocoaError.userCancelled: the user has not allowed the app to change the photo
    func save(_ edit: PhotoAdjustment,
              settings: PipelineSettings,
              of input: PhotoEditingInput,
              to destination: PhotoSaveDestination,
              completion: @escaping (Result<String, Error>) -> Void)
}

final class PhotoSavingServiceImplementation: PhotoSavingService {

    // MARK: - Injected

    var photoRenderingService: PhotoRenderingService!
    var controlPhotosStorage: ControlPhotosStorage!

    // MARK: - Private

    /// Rendering a full size photo must not block the main thread. The
    /// buffers of 48 MP are too big to wait for a later release
    private let queue = DispatchQueue(label: "control.camera.photoSaving",
                                      qos: .userInitiated,
                                      autoreleaseFrequency: .workItem)

    func save(_ edit: PhotoAdjustment,
              settings: PipelineSettings,
              of input: PhotoEditingInput,
              to destination: PhotoSaveDestination,
              completion: @escaping (Result<String, Error>) -> Void) {
        queue.async {
            let result = Result { () throws -> String in
                guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [input.photoIdentifier],
                                                      options: nil).firstObject else {
                    throw CocoaError(.fileNoSuchFile)
                }

                switch destination {
                case .copy:
                    return try self.saveCopy(of: input, asset: asset, edit: edit, settings: settings)
                case .convertedCopy(let type):
                    return try self.saveConvertedCopy(of: input, asset: asset, edit: edit, settings: settings, type: type)
                case .replacement:
                    return try self.replace(input, asset: asset, edit: edit, settings: settings)
                }
            }

            DispatchQueue.main.async {
                if case .success(let identifier) = result, identifier != input.photoIdentifier, input.isShotWithControl {
                    self.controlPhotosStorage.add(identifier,
                                                  presetName: self.controlPhotosStorage.presetName(ofPhotoWith: input.photoIdentifier))
                }

                completion(result)
            }
        }
    }

}

// MARK: - Queue
private extension PhotoSavingServiceImplementation {

    func saveCopy(of input: PhotoEditingInput,
                  asset: PHAsset,
                  edit: PhotoAdjustment,
                  settings: PipelineSettings) throws -> String {
        let source = try PhotoSource(data: input.data)
        let type: UTType

        // Before iOS 17 the edit of a new photo can only be a JPEG
        if #available(iOS 17.0, *), source.type == .heic {
            type = .heic
        } else {
            type = .jpeg
        }

        let file = try makeFile(from: source, edit: edit, settings: settings, type: type)
        let adjustmentData = try edit.makeAdjustmentData(isShotWithControl: input.isShotWithControl)

        return try createPhoto(like: asset, data: input.data, type: source.type) { output in
            output.adjustmentData = adjustmentData
            try self.write(file, of: type, to: output)
        }
    }

    func saveConvertedCopy(of input: PhotoEditingInput,
                           asset: PHAsset,
                           edit: PhotoAdjustment,
                           settings: PipelineSettings,
                           type: UTType) throws -> String {
        let file = try makeFile(from: try PhotoSource(data: input.data), edit: edit, settings: settings, type: type)

        return try createPhoto(like: asset, data: file, type: type)
    }

    func replace(_ input: PhotoEditingInput,
                 asset: PHAsset,
                 edit: PhotoAdjustment,
                 settings: PipelineSettings) throws -> String {
        let source = try PhotoSource(data: input.data)
        let output = PHContentEditingOutput(contentEditingInput: input.contentEditingInput)
        let type: UTType

        if #available(iOS 17.0, *) {
            type = source.type == .heic ? .heic : .jpeg
        } else {
            type = UTType(filenameExtension: output.renderedContentURL.pathExtension) ?? .jpeg
        }

        try write(try makeFile(from: source, edit: edit, settings: settings, type: type), of: type, to: output)
        // The look of the other app is under this edit and can not be taken off
        output.adjustmentData = try edit.makeAdjustmentData(isShotWithControl: input.isShotWithControl,
                                                            isOverAnotherEdit: input.isEditedElsewhere)

        try performChanges {
            PHAssetChangeRequest(for: asset).contentEditingOutput = output
        }

        return input.photoIdentifier
    }

    func makeFile(from source: PhotoSource,
                  edit: PhotoAdjustment,
                  settings: PipelineSettings,
                  type: UTType) throws -> Data {
        return try photoRenderingService.makeFile(from: source,
                                                  development: edit.development ?? PhotoDevelopment(),
                                                  settings: settings,
                                                  type: type)
    }

    func write(_ file: Data, of type: UTType, to output: PHContentEditingOutput) throws {
        if #available(iOS 17.0, *) {
            try file.write(to: output.renderedContentURL(for: type), options: .atomic)
        } else {
            try file.write(to: output.renderedContentURL, options: .atomic)
        }
    }

    /// The new photo stands next to the old one: it has the same date and place
    /// - Parameter edit: nil for a photo without an edit
    func createPhoto(like asset: PHAsset,
                     data: Data,
                     type: UTType,
                     edit: ((PHContentEditingOutput) throws -> Void)? = nil) throws -> String {
        let options = PHAssetResourceCreationOptions()
        let originalName = PHAssetResource.assetResources(for: asset).first(where: { $0.type == .photo })?.originalFilename

        if let name = originalName, let pathExtension = type.preferredFilenameExtension {
            options.originalFilename = "\((name as NSString).deletingPathExtension).\(pathExtension.uppercased())"
        }

        var identifier: String?
        var editError: Error?

        do {
            try performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: options)
                request.creationDate = asset.creationDate
                request.location = asset.location

                guard let placeholder = request.placeholderForCreatedAsset else { return }

                identifier = placeholder.localIdentifier

                guard let edit = edit else { return }

                // Photos accepts it only after the original
                let output = PHContentEditingOutput(placeholderForCreatedAsset: placeholder)

                do {
                    try edit(output)
                } catch {
                    editError = error
                }

                // Without its file the whole change fails, so there is never a copy without the edit
                request.contentEditingOutput = output
            }
        } catch {
            throw editError ?? error
        }

        guard let identifier = identifier else {
            throw editError ?? CocoaError(.fileWriteUnknown)
        }

        return identifier
    }

    func performChanges(_ changes: @escaping () -> Void) throws {
        do {
            try PHPhotoLibrary.shared().performChangesAndWait(changes)
        } catch let error as PHPhotosError where error.code == .userCancelled {
            throw CocoaError(.userCancelled)
        }
    }

}
