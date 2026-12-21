//
//  FeatureFlags.swift
//  control.camera
//

import Foundation

enum FeatureFlags {

    /// The new photo pipeline (CameraPipelineService) for the preview and
    /// the saved photo. Off by default; enable it with the launch argument
    /// `-feature.newPipeline YES` or the same UserDefaults key
    static let isNewPipelineEnabled = UserDefaults.standard.bool(forKey: "feature.newPipeline")

}
