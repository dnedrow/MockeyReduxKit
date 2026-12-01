import Foundation
import MockeyReduxLib
import os

/// A storage of a test, which records the definitions and the records of picks that it is given, and which
/// can refuse to save either.
final class RecordingStorage: DefinitionStorage {
    private struct State: Sendable {
        var held: Definitions
        var saves: [Definitions] = []
        var record: Data?
        var recordSaves: [Data?] = []
        var refusesToSave: Bool
        var refusesToSaveRecords: Bool
        var failsAfterSaving = false
    }

    private let state: OSAllocatedUnfairLock<State>
    private let failsToLoadRecord: Bool

    init(
        holding definitions: Definitions = .empty,
        record: Data? = nil,
        refusesToSave: Bool = false,
        refusesToSaveRecords: Bool = false,
        failsToLoadRecord: Bool = false
    ) {
        let initial = State(
            held: definitions,
            record: record,
            refusesToSave: refusesToSave,
            refusesToSaveRecords: refusesToSaveRecords
        )
        state = OSAllocatedUnfairLock(initialState: initial)
        self.failsToLoadRecord = failsToLoadRecord
    }

    /// The definitions that the storage holds.
    var held: Definitions {
        state.withLock { $0.held }
    }

    /// The definitions of every save, in the order of the saves.
    var saves: [Definitions] {
        state.withLock { $0.saves }
    }

    /// The record of picks that the storage holds, or `nil` when it holds none.
    var record: Data? {
        state.withLock { $0.record }
    }

    /// What the storage was given at every save of a record, in the order of the saves. `nil` stands for
    /// being told to keep no record.
    var recordSaves: [Data?] {
        state.withLock { $0.recordSaves }
    }

    /// Lets the storage refuse every save from now on, of definitions and of records.
    func stopSaving() {
        state.withLock { state in
            state.refusesToSave = true
            state.refusesToSaveRecords = true
        }
    }

    /// Lets the storage refuse to save and to remove a record from now on. It still saves definitions.
    func stopSavingRecords() {
        state.withLock { $0.refusesToSaveRecords = true }
    }

    /// Lets the storage refuse to save definitions from now on. It still saves and removes a record.
    func stopSavingDefinitions() {
        state.withLock { $0.refusesToSave = true }
    }

    /// Lets the storage fail from now on right after it stored the definitions of a save. That stands for an
    /// app that is ended after a save: the storage holds the definitions, and the store does nothing more for
    /// that import.
    func failAfterSavingDefinitions() {
        state.withLock { $0.failsAfterSaving = true }
    }

    func load() -> Definitions {
        held
    }

    func save(_ definitions: Definitions) throws(StorageFailure) {
        guard state.withLock({ $0.refusesToSave }) == false else {
            throw StorageFailure("The storage refuses to save.")
        }
        let endsHere = state.withLock { state in
            state.held = definitions
            state.saves.append(definitions)
            return state.failsAfterSaving
        }
        guard endsHere == false else {
            throw StorageFailure("The app ended after the save.")
        }
    }

    func loadPickRecord() throws(StorageFailure) -> Data? {
        guard failsToLoadRecord == false else {
            throw StorageFailure("The storage cannot read its record.")
        }
        return record
    }

    func savePickRecord(_ record: Data?) throws(StorageFailure) {
        guard state.withLock({ $0.refusesToSaveRecords }) == false else {
            throw StorageFailure("The storage refuses to save a record.")
        }
        state.withLock { state in
            state.record = record
            state.recordSaves.append(record)
        }
    }
}

/// A storage of a test that cannot give its definitions, and that cannot give its record either.
struct UnreadableStorage: DefinitionStorage {
    func load() throws(StorageFailure) -> Definitions {
        throw StorageFailure("The storage cannot be read.")
    }

    func save(_ definitions: Definitions) {}

    func loadPickRecord() throws(StorageFailure) -> Data? {
        throw StorageFailure("The storage cannot be read.")
    }

    func savePickRecord(_ record: Data?) {}
}

extension Data {
    /// A definitions document that holds the service `Customers` and nothing else.
    static let customersOnly = Data(
        #"{"services": [{"id": "svc-customers", "name": "Customers", "mockUrl": "customer/{id}"}]}"#.utf8
    )

    /// A definitions document of a format that is newer than the ones that are read.
    static let newerFormat = Data(#"{"formatVersion": 2, "services": []}"#.utf8)
}
