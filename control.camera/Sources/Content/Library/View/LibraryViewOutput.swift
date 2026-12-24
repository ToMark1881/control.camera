//  VIPER Template created by Vladyslav Vdovychenko
//
//  LibraryViewOutput.swift
//  control.camera
//

import UIKit

protocol LibraryViewOutput: AnyObject {
    func onViewDidLoad()
    func onSelectPhoto(at index: Int)
    /// - Returns: cancels the request
    func requestImage(at index: Int,
                      pixelSize: CGSize,
                      completion: @escaping (UIImage) -> Void) -> (() -> Void)
    /// What VoiceOver reads for the photo
    func photoDescription(at index: Int) -> String?
    func photoMarks(at index: Int) -> LibraryPhotoMarks
    func onFilterButtonTap()
    func onShareButtonTap(_ button: UIView)
    func onDeleteButtonTap()
    func onEditButtonTap()
    func onMessageButtonTap()
    /// The closing animation has finished
    func onClosed()
}
