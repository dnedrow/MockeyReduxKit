import Foundation
import MockeyReduxKit
import os

/// A storage of a test, which records the definitions that it is given and can refuse to save.
final class RecordingStorage: DefinitionStorage {
    private struct State: Sendable {
        var held: Definitions
        var saves: [Definitions] = []
    }

    private let state: OSAllocatedUnfairLock<State>
    private let refusesToSave: Bool

    init(holding definitions: Definitions = .empty, refusesToSave: Bool = false) {
        state = OSAllocatedUnfairLock(initialState: State(held: definitions))
        self.refusesToSave = refusesToSave
    }

    /// The definitions that the storage holds.
    var held: Definitions {
        state.withLock { $0.held }
    }

    /// The definitions of every save, in the order of the saves.
    var saves: [Definitions] {
        state.withLock { $0.saves }
    }

    func load() -> Definitions {
        held
    }

    func save(_ definitions: Definitions) throws(StorageFailure) {
        guard refusesToSave == false else {
            throw StorageFailure("The storage refuses to save.")
        }
        state.withLock { state in
            state.held = definitions
            state.saves.append(definitions)
        }
    }
}

/// A storage of a test that cannot give its definitions.
struct UnreadableStorage: DefinitionStorage {
    func load() throws(StorageFailure) -> Definitions {
        throw StorageFailure("The storage cannot be read.")
    }

    func save(_ definitions: Definitions) {}
}

extension Data {
    /// A definitions document that holds the service `Customers` and nothing else.
    static let customersOnly = Data(
        #"{"services": [{"id": "svc-customers", "name": "Customers", "mockUrl": "customer/{id}"}]}"#.utf8
    )

    /// A definitions document of a format that is newer than the ones that are read.
    static let newerFormat = Data(#"{"formatVersion": 2, "services": []}"#.utf8)
}
