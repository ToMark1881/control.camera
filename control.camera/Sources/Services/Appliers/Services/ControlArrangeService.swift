//
//  ControlArrangeService.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 21.03.2024.
//

import Foundation

protocol ControlArrangeService {
    
    var isArrangeModeActivated: Bool { get set }
    var controlArrangement: [ControlType] { get }
    /// The board differs from the one that comes with the app
    var isCustomized: Bool { get }
    
    func update(control: ControlType, at index: Int)
    /// Swaps the controls of two grid slots
    func moveControl(from sourceIndex: Int, to destinationIndex: Int)
}

class ControlArrangeServiceImplementation: ControlArrangeService {
    
    private enum Constants {
        static let pagesCount = 3
    }

    /// The sixth row of the screen is occupied by the fixed dock,
    /// so the arrangeable grid is 3 columns by 5 rows. Slots go down
    /// the columns: 0...4 is the left one, top to bottom
    static let `default` = ControlArrangeServiceImplementation(storageKey: "userDefaultsArrangementKey",
                                                               defaultBoardName: "DefaultControlArrangement",
                                                               controlsPerPage: 3 * 5)

    /// The board of the photo editor: 3 rows, the photo is seen above them
    static let editor = ControlArrangeServiceImplementation(storageKey: "userDefaultsEditorArrangementKey",
                                                            defaultBoardName: "DefaultEditorArrangement",
                                                            controlsPerPage: 3 * 3)

    private let storageKey: String
    /// The JSON file in the bundle
    private let defaultBoardName: String
    private let controlsPerPage: Int
    private let totalControlsCount: Int

    weak var analyticsService: AnalyticsService?
    
    var isArrangeModeActivated: Bool = false

    init(storageKey: String, defaultBoardName: String, controlsPerPage: Int) {
        self.storageKey = storageKey
        self.defaultBoardName = defaultBoardName
        self.controlsPerPage = controlsPerPage
        totalControlsCount = controlsPerPage * Constants.pagesCount
    }
    
    var controlArrangement: [ControlType] {
        if isArrangeModeActivated {
            return temporaryControlArrangement
        } else {
            return savedInStorageControlArrangement ?? defaultControlArrangement
        }
    }
    
    var isCustomized: Bool {
        return temporaryControlArrangement != defaultControlArrangement
    }

    private lazy var defaultControlArrangement: [ControlType] = {
        let decoder = JSONDecoder()
        var controlArrangements = [ControlType](repeating: .empty, count: totalControlsCount)

        guard let url = Bundle.main.url(forResource: defaultBoardName, withExtension: "json") else {
            fatalError("Couldn't load \(defaultBoardName)")
        }

        do {
            let data = try Data(contentsOf: url)
            let arrangements = try decoder.decode([ControlArrangement].self, from: data)

            for arrangement in arrangements where isValid(arrangement) {
                let index = (arrangement.page * controlsPerPage) + arrangement.index
                controlArrangements[index] = arrangement.type
            }
        } catch let error {
            print(error)
        }

        return controlArrangements
    }()

    private var savedInStorageControlArrangement: [ControlType]? {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else {
            return nil
        }

        var controlArrangements = [ControlType](repeating: .empty, count: totalControlsCount)
        let decoder = JSONDecoder()

        do {
            let arrangements = try decoder.decode([ControlArrangement].self, from: data)

            for arrangement in arrangements where isValid(arrangement) {
                let index = (arrangement.page * controlsPerPage) + arrangement.index
                controlArrangements[index] = arrangement.type
            }
        } catch let error {
            print(error)
        }

        return controlArrangements
    }

    /// Dock controls live in their own fixed row, and arrangements saved
    /// before the dock was introduced may still reference them or the
    /// removed sixth row, so such entries are dropped on load
    private func isValid(_ arrangement: ControlArrangement) -> Bool {
        return !arrangement.type.isDockControl
            && arrangement.index < controlsPerPage
            && arrangement.page < Constants.pagesCount
    }
    
    private lazy var temporaryControlArrangement: [ControlType] = { return savedInStorageControlArrangement ?? defaultControlArrangement }()
    
    func update(control: ControlType, at index: Int) {
        // Dock controls can not be placed into the grid
        guard !control.isDockControl else {
            return
        }

        let previousArrangement = temporaryControlArrangement
        defer { trackChanges(since: previousArrangement) }

        // just clear control at index
        if control == .empty {
            temporaryControlArrangement[index] = .empty
            saveToStorage()
            return
        }
        
        // clear control if presented at index
        if let firstIndex = temporaryControlArrangement.firstIndex(where: { $0 == control }) {
            temporaryControlArrangement[firstIndex] = .empty
        }
        
        temporaryControlArrangement[index] = control
        saveToStorage()
    }
    
    func moveControl(from sourceIndex: Int, to destinationIndex: Int) {
        guard sourceIndex != destinationIndex,
              temporaryControlArrangement.indices.contains(sourceIndex),
              temporaryControlArrangement.indices.contains(destinationIndex) else {
            return
        }

        temporaryControlArrangement.swapAt(sourceIndex, destinationIndex)
        saveToStorage()
    }

    /// A control moved to another slot is neither added nor removed
    private func trackChanges(since previousArrangement: [ControlType]) {
        let previous = Set(previousArrangement).subtracting([.empty])
        let current = Set(temporaryControlArrangement).subtracting([.empty])

        for control in previous.subtracting(current) {
            analyticsService?.track(.boardChanged, parameters: ["action": "remove", "control": control.rawValue])
        }

        for control in current.subtracting(previous) {
            analyticsService?.track(.boardChanged, parameters: ["action": "add", "control": control.rawValue])
        }
    }

    private func saveToStorage() {
        let perPage = controlsPerPage
        var controlArrangements: [ControlArrangement] = []
        
        for index in temporaryControlArrangement.indices {
            var controlIndex: Int
            var page: Int = 0
            
            if index < perPage {
                controlIndex = index
            } else {
                controlIndex = (index % perPage)
                page = Int(index / perPage)
            }
            
            let arrangement = ControlArrangement(page: page, index: controlIndex, type: temporaryControlArrangement[index])
            controlArrangements.append(arrangement)
        }
        
        let encoder = JSONEncoder()
        do {
            let data = try encoder.encode(controlArrangements)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch let error {
            print(error)
        }
    }
    
}
