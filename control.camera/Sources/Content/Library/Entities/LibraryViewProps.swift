//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryViewProps.swift
//  control.camera
//

import Foundation

struct LibraryViewProps {
    let title: String
    let subtitle: String
    let counter: String?
    /// How many photos the grid has
    let total: String
    let filterTitle: String
    /// nil when there is no photo
    let details: LibraryDetailsViewProps?
    /// The photo is being prepared for the share sheet
    let isSharing: Bool
    let isDeleteEnabled: Bool
    /// The button takes the place of the counter
    let isEditAvailable: Bool
    /// Takes the place of the photos when there is nothing to show
    let message: LibraryMessageViewProps?
}
