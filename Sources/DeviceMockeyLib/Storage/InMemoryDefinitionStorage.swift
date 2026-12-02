import Foundation

/// Storage that keeps the definitions and the record of picks in memory and touches no file.
///
/// Both are gone when the process ends. A definition store that is given no storage uses in-memory storage.
public struct InMemoryDefinitionStorage: DefinitionStorage {
    private var definitions: Definitions
    private var pickRecord: Data?

    /// Creates in-memory storage that holds the given definitions and no record of picks.
    ///
    /// - Parameter definitions: The definitions that the storage holds until others are saved.
    public init(_ definitions: Definitions = .empty) {
        self.definitions = definitions
    }

    /// Returns the definitions that were saved last, or the ones that the storage was created with.
    public func load() -> Definitions {
        definitions
    }

    /// Keeps the definitions in the place of the ones that the storage holds.
    ///
    /// - Parameter definitions: The definitions to keep.
    public mutating func save(_ definitions: Definitions) {
        self.definitions = definitions
    }

    /// Returns the record of picks that was saved last, or `nil` when the storage holds none.
    public func loadPickRecord() -> Data? {
        pickRecord
    }

    /// Keeps the record of picks in the place of the one that the storage holds, or keeps none for `nil`.
    ///
    /// - Parameter record: The bytes of the record, or `nil` to keep no record.
    public mutating func savePickRecord(_ record: Data?) {
        pickRecord = record
    }
}
