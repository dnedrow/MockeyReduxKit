/// A storage that keeps the definitions in memory and touches no file.
///
/// The definitions are gone when the process ends. A definition store that is created without a storage
/// uses this one.
public struct InMemoryDefinitionStorage: DefinitionStorage {
    private var definitions: Definitions

    /// Creates a storage that holds the given definitions.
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
}
