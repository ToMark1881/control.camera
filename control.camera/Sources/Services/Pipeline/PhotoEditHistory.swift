//
//  PhotoEditHistory.swift
//  control.camera
//

import Foundation

/// The edit on the screen and the steps that led to it. One turn of a dial
/// is one step, however many values it has passed
struct PhotoEditHistory {

    private(set) var opening: PhotoAdjustment
    /// The last finished step
    private(set) var committed: PhotoAdjustment
    private var undoStack = [PhotoAdjustment]()
    private var redoStack = [PhotoAdjustment]()

    /// Can be changed many times before `commit`
    var current: PhotoAdjustment

    var canUndo: Bool {
        return !undoStack.isEmpty || current != committed
    }

    var canRedo: Bool {
        return !redoStack.isEmpty && current == committed
    }

    /// There is something to save or to lose
    var isChanged: Bool {
        // The name of the look is not a part of it
        var edit = current
        edit.presetId = opening.presetId

        return edit != opening
    }

    init(opening: PhotoAdjustment) {
        self.opening = opening
        committed = opening
        current = opening
    }

    mutating func commit() {
        guard current != committed else { return }

        undoStack.append(committed)
        redoStack = []
        committed = current
    }

    /// Changes all the steps and adds none
    mutating func updateAll(_ change: (inout PhotoAdjustment) -> Void) {
        change(&opening)
        change(&committed)
        change(&current)
        undoStack.indices.forEach({ change(&undoStack[$0]) })
        redoStack.indices.forEach({ change(&redoStack[$0]) })
    }

    /// The look on the screen has been saved as a preset: it is not a step
    mutating func setPreset(_ id: UUID) {
        commit()
        current.presetId = id
        committed.presetId = id
    }

    mutating func undo() {
        commit()

        guard let previous = undoStack.popLast() else { return }

        redoStack.append(committed)
        committed = previous
        current = previous
    }

    mutating func redo() {
        // A new change closes the way forward
        commit()

        guard let next = redoStack.popLast() else { return }

        undoStack.append(committed)
        committed = next
        current = next
    }

}
