//
//  FeatureFlags.swift
//  control.camera
//

import Foundation

enum FeatureFlags {

    /// The new photo pipeline (CameraPipelineService) for the preview and
    /// the saved photo. On by default; the previous implementation comes
    /// back with the launch argument `-feature.legacyPipeline YES` or the
    /// same UserDefaults key
    static let isNewPipelineEnabled = !UserDefaults.standard.bool(forKey: "feature.legacyPipeline")

    /// The Edit button of the library. The editor draws with the new
    /// pipeline only
    static let isPhotoEditorEnabled = isNewPipelineEnabled

}
