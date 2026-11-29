import Foundation

/// A storage that keeps the definitions in one file, which is a definitions document.
///
/// A save replaces the file in one step, so a reader of the file never sees a part of a document. The storage
/// chooses no location: the app knows where its data belongs, which protection it needs, and whether it is
/// backed up.
public struct FileDefinitionStorage: DefinitionStorage {
    /// The file that holds the definitions document.
    public let fileURL: URL

    /// Creates a storage for the given file.
    ///
    /// Nothing is created yet: the file and its directory come into being when definitions are saved.
    ///
    /// - Parameter fileURL: The file that holds the definitions document.
    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// Returns the definitions of the file.
    ///
    /// - Returns: The definitions, which are ``Definitions/empty`` when the file does not exist.
    /// - Throws: A ``StorageFailure`` that names the file when it cannot be read as a definitions document.
    public func load() throws(StorageFailure) -> Definitions {
        guard let document = try contents() else {
            return .empty
        }
        do {
            return try DefinitionsDocument.definitions(from: document)
        } catch {
            let message = "The file '\(fileURL.path)' cannot be read as a definitions document. \(error)"
            throw StorageFailure(message, file: fileURL, fault: error)
        }
    }

    /// Writes the definitions to the file as a definitions document, in the place of what the file holds.
    ///
    /// The directory of the file is created when it does not exist. The file is written beside its place
    /// and moved there in one step, so it holds the old document or the new one, and never a part of one.
    ///
    /// - Parameter definitions: The definitions to write.
    /// - Throws: A ``StorageFailure`` that names the file when it cannot be written.
    public func save(_ definitions: Definitions) throws(StorageFailure) {
        do {
            let document = try DefinitionsDocument.data(for: definitions)
            let directory = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try document.write(to: fileURL, options: .atomic)
        } catch {
            let message = "The definitions cannot be saved to the file '\(fileURL.path)'. \(error.localizedDescription)"
            throw StorageFailure(message, file: fileURL)
        }
    }

    /// Returns the bytes of the file, or `nil` when the file does not exist.
    private func contents() throws(StorageFailure) -> Data? {
        do {
            return try Data(contentsOf: fileURL)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        } catch {
            let message = "The file '\(fileURL.path)' cannot be read. \(error.localizedDescription)"
            throw StorageFailure(message, file: fileURL)
        }
    }
}
