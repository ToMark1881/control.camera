//
//  ShootSummary.swift
//  control.camera
//

import Foundation

/// What was shot during one visit to the camera. Sent as a single
/// analytics event, so taking many photos does not cost many events
struct ShootSummary {

    enum Trigger: String {
        case screen
        /// A volume button or the Camera Control
        case button
    }

    struct Shot {
        /// "off", "own", the name of a film, or "locked" for a film that
        /// was selected without PRO and so was not applied
        let preset: String
        let format: String
        let lens: String
        let trigger: Trigger
        /// Controls set by the user, not by the selected preset
        let controls: Set<ControlType>
    }

    private enum Constants {
        static let photosBounds = [0, 1, 5, 20, 50]
        static let mixedValue = "mixed"
    }

    private(set) var photosCount = 0
    private var values = [String: String]()
    private var controls = Set<ControlType>()

    mutating func add(_ shot: Shot) {
        photosCount += 1
        controls.formUnion(shot.controls)

        let shotValues = ["preset": shot.preset,
                          "format": shot.format,
                          "lens": shot.lens,
                          "trigger": shot.trigger.rawValue]

        values.merge(shotValues) { $0 == $1 ? $0 : Constants.mixedValue }
    }

    /// Every used control is a parameter of its own: TelemetryDeck can not
    /// split a list into its items
    var parameters: [String: String] {
        var parameters = values
        parameters["photos"] = AnalyticsBucket.string(for: photosCount, bounds: Constants.photosBounds)

        for control in controls {
            parameters["control.\(control.rawValue)"] = "true"
        }

        return parameters
    }

}
