import Foundation

/// Holds the current definitions, and keeps them in a storage.
///
/// A store starts with the definitions of its storage. An import puts the definitions of a document in the
/// place of all current definitions. It saves them first and makes them current afterwards, so the storage
/// never holds other definitions than the store. Imports take effect one after the other.
public actor DefinitionStore {
    /// The current definitions.
    ///
    /// A value that was read does not change: an import gives the store a new value.
    public private(set) var definitions: Definitions

    /// How many imports took effect. Whoever compiles something from the definitions keeps it for one
    /// revision, and compiles again for the next one.
    private(set) var revision = 0

    /// The current definitions with their revision, in one read.
    var snapshot: DefinitionsSnapshot {
        DefinitionsSnapshot(revision: revision, definitions: definitions)
    }

    private var storage: any DefinitionStorage

    /// Creates a store with the definitions of the given storage.
    ///
    /// - Parameter storage: Where the store keeps its definitions. Without one, the store keeps them in
    ///   memory, and they are gone when the process ends.
    /// - Throws: A ``StorageFailure`` when the storage cannot give its definitions.
    public init(storage: any DefinitionStorage = InMemoryDefinitionStorage()) throws(StorageFailure) {
        self.definitions = try storage.load()
        self.storage = storage
    }

    /// Puts the definitions of a definitions document in the place of all current definitions.
    ///
    /// Nothing of the definitions from before remains, and every definition of the document keeps its
    /// identifier. The import reports success only after the storage holds the new definitions.
    ///
    /// - Parameter document: The bytes of the document, which is JSON in UTF-8.
    /// - Returns: The definitions of the document, which are the current definitions now.
    /// - Throws: The ``DocumentFault`` of a document that is refused, or the ``StorageFailure`` of a storage
    ///   that cannot store the definitions. Either way, the current definitions and what the storage holds
    ///   are as they were before.
    @discardableResult
    public func importDocument(_ document: Data) throws -> Definitions {
        let imported = try DefinitionsDocument.definitions(from: document)
        try storage.save(imported)
        definitions = imported
        revision += 1
        return imported
    }
}

/// The definitions of a store at one moment, with the number of imports that had taken effect by then.
struct DefinitionsSnapshot: Sendable {
    /// How many imports had taken effect.
    let revision: Int

    /// The definitions that were current.
    let definitions: Definitions
}
