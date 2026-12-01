import Foundation

/// Where a definition store keeps what lasts from one launch of an app to the next: the definitions of the
/// document that was imported last, and the record of the picks that were made since.
///
/// A storage gives back the definitions that it was given last, and the record that it was given last. The
/// package brings a storage that keeps both in memory, see ``InMemoryDefinitionStorage``, and one that keeps
/// them in files, see ``FileDefinitionStorage``. An app can put its own in that place.
///
/// A definition store gives its storage the definitions of a document when it imports one, as the document
/// states them. It saves nothing when a plan is applied, so a storage needs to know nothing of plans.
///
/// The record of picks is bytes that a storage keeps and does not read: the store alone writes and reads
/// them. A store asks its storage for the record when it starts, and it can ask again when a document is
/// imported. It gives its storage a record whenever a pick is made, and it tells the storage to keep none
/// when the picks are taken back and when a document is imported.
///
/// A definition store uses its storage for one thing at a time: it never asks for a save while another save
/// or a load is under way. A storage therefore serves one store.
public protocol DefinitionStorage: Sendable {
    /// Returns the definitions that the storage holds.
    ///
    /// - Returns: The definitions, which are ``Definitions/empty`` for a storage that holds nothing yet.
    /// - Throws: A ``StorageFailure`` when what the storage holds cannot be read.
    func load() throws(StorageFailure) -> Definitions

    /// Stores the definitions in the place of the definitions that the storage holds.
    ///
    /// The definitions are stored when this method returns: a `load()` after that returns them. The record of
    /// picks stays as it is: the store says what becomes of it.
    ///
    /// - Parameter definitions: The definitions to store.
    /// - Throws: A ``StorageFailure`` when the definitions cannot be stored.
    mutating func save(_ definitions: Definitions) throws(StorageFailure)

    /// Returns the record of picks that the storage holds.
    ///
    /// - Returns: The bytes of the record as the storage was given them, or `nil` for a storage that holds no
    ///   record.
    /// - Throws: A ``StorageFailure`` when the record cannot be read.
    func loadPickRecord() throws(StorageFailure) -> Data?

    /// Stores the record of picks in the place of the one that the storage holds, or removes the record.
    ///
    /// The record is stored when this method returns: a `loadPickRecord()` after that returns it. The storage
    /// keeps the bytes as they are, and it changes nothing of the definitions that it holds.
    ///
    /// - Parameter record: The bytes of the record, or `nil` to keep no record. Removing a record that the
    ///   storage does not hold succeeds.
    /// - Throws: A ``StorageFailure`` when the record cannot be stored or removed.
    mutating func savePickRecord(_ record: Data?) throws(StorageFailure)
}

/// Tells that definitions or a record of picks could not be loaded from a storage, or could not be saved to
/// it.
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
