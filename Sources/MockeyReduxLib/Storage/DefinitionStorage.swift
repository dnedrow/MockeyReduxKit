import Foundation

/// Where a definition store keeps its definitions from one launch of an app to the next.
///
/// A storage holds definitions and nothing else, and it gives back the definitions that it was given last.
/// The package brings a storage that keeps them in memory, see ``InMemoryDefinitionStorage``, and one that
/// keeps them in a file, see ``FileDefinitionStorage``. An app can put its own in that place.
///
/// A definition store gives its storage the definitions of a document when it imports one, as the document
/// states them. It saves nothing when a plan is applied, so a storage needs to know nothing of plans.
///
/// A definition store uses its storage for one thing at a time: it never asks for a save while another save
/// or a load is under way. A storage therefore serves one store.
public protocol DefinitionStorage: Sendable {
    /// Returns the definitions that the storage holds.
    ///
    /// - Returns: The definitions, which are ``Definitions/empty`` for a storage that holds nothing yet.
    /// - Throws: A ``StorageFailure`` when what the storage holds cannot be read.
    func load() throws(StorageFailure) -> Definitions

    /// Stores the definitions in the place of everything that the storage holds.
    ///
    /// The definitions are stored when this method returns: a `load()` after that returns them.
    ///
    /// - Parameter definitions: The definitions to store.
    /// - Throws: A ``StorageFailure`` when the definitions cannot be stored.
    mutating func save(_ definitions: Definitions) throws(StorageFailure)
}

/// Tells that definitions could not be loaded from a storage, or could not be saved to it.
public struct StorageFailure: Error, Hashable, Sendable {
    /// What happened, in words for whoever looks after the storage.
    public let message: String

    /// The file that the failure is about, or `nil` for a failure that is about no file.
    public let file: URL?

    /// What is wrong with the definitions document of the storage, or `nil` when something else failed.
    public let fault: DocumentFault?

    /// Creates a failure of a storage.
    ///
    /// - Parameters:
    ///   - message: What happened, in words for whoever looks after the storage.
    ///   - file: The file that the failure is about.
    ///   - fault: What is wrong with the definitions document of the storage.
    public init(_ message: String, file: URL? = nil, fault: DocumentFault? = nil) {
        self.message = message
        self.file = file
        self.fault = fault
    }
}

extension StorageFailure: CustomStringConvertible, LocalizedError {
    /// What happened, in words for whoever looks after the storage.
    public var description: String {
        message
    }

    /// What happened, in words for whoever looks after the storage.
    public var errorDescription: String? {
        message
    }
}
