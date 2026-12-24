//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryViewInput.swift
//  control.camera
//

import Foundation

protocol LibraryViewInput: BaseViewControllerProtocol {
    func setup(with props: LibraryViewProps)
    /// Reloads the photo and the strip, both stand on the same photo after it
    /// - Parameter isSelectedRemoved: the photo that was selected is the only one that has gone
    func showPhotos(count: Int, selectedIndex: Int, isSelectedRemoved: Bool)
    /// Reloads the grid. Until then it can not be opened
    func showGrid(with sections: [LibraryGridSectionViewProps], isScrolledToSelected: Bool)
    /// A line over the photo that goes away by itself
    func showToast(_ text: String)
}
