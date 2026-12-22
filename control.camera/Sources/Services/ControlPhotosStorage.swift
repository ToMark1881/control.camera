//
//  ControlPhotosStorage.swift
//  control.camera
//

import UIKit

/// Remembers which photos of the library were shot with the app: Photos itself
/// does not tell it. To be used on the main thread
protocol ControlPhotosStorage: AnyObject {
    var identifiers: Set<String> { get }
    /// The app was installed again, moved to another device or updated from
    /// a version that did not remember its photos
    var needsRestoring: Bool { get }

    /// - Parameter presetName: as it was at the moment of the shot
    func add(_ identifier: String, presetName: String?)
    func presetName(ofPhotoWith identifier: String) -> String?
    func finishRestoring(with foundIdentifiers: Set<String>)
}

final class ControlPhotosStorageImplementation: ControlPhotosStorage {

    private enum Constants {
        static let identifiersKey = "userDefaultsControlPhotosKey"
        static let presetNamesKey = "userDefaultsControlPhotosPresetsKey"
        static let restoredDeviceKey = "userDefaultsControlPhotosRestoredDeviceKey"
    }

    static let `default` = ControlPhotosStorageImplementation()

    // ponytail: rewritten whole on every shot, about 40 bytes per photo.
    // A file to append to if somebody shoots tens of thousands
    private(set) lazy var identifiers = Set(UserDefaults.standard.stringArray(forKey: Constants.identifiersKey) ?? [])

    private lazy var presetNames = UserDefaults.standard.dictionary(forKey: Constants.presetNamesKey) as? [String: String] ?? [:]

    var needsRestoring: Bool {
        return UserDefaults.standard.string(forKey: Constants.restoredDeviceKey) != deviceIdentifier
    }

    /// The identifiers of photos are different on every device
    private var deviceIdentifier: String {
        return UIDevice.current.identifierForVendor?.uuidString ?? ""
    }

    func add(_ identifier: String, presetName: String?) {
        add([identifier])

        if let presetName = presetName {
            presetNames[identifier] = presetName
            UserDefaults.standard.set(presetNames, forKey: Constants.presetNamesKey)
        }
    }

    func presetName(ofPhotoWith identifier: String) -> String? {
        return presetNames[identifier]
    }

    func finishRestoring(with foundIdentifiers: Set<String>) {
        add(foundIdentifiers)
        UserDefaults.standard.set(deviceIdentifier, forKey: Constants.restoredDeviceKey)
    }

    private func add(_ newIdentifiers: Set<String>) {
        identifiers.formUnion(newIdentifiers)
        UserDefaults.standard.set(Array(identifiers), forKey: Constants.identifiersKey)
    }

}
