import Foundation

/// Storage that keeps the definitions in one file, which is a definitions document, and the record of picks
/// in a second file beside it.
///
/// A save replaces its file in one step, so a reader of a file never sees a part of a document or of a
/// record. The storage chooses no location: the app knows where its data belongs, which protection it needs,
/// and whether it is backed up. ``pickRecordURL`` states the file of the record, so that an app can treat
/// both files alike.
public struct FileDefinitionStorage: DefinitionStorage {
    /// The file that holds the definitions document.
    public let fileURL: URL

    /// The file that holds the record of picks.
    ///
    /// It lies in the directory of ``fileURL`` and has the name of that file with `.picks` in front of its
    /// extension: `definitions.json` gives `definitions.picks.json`. A name without an extension gets
    /// `.picks` at its end. The file exists only while the storage holds a record.
    public var pickRecordURL: URL {
        let fileExtension = fileURL.pathExtension
        let named = fileURL.deletingPathExtension().appendingPathExtension("picks")
        return fileExtension.isEmpty ? named : named.appendingPathExtension(fileExtension)
    }

    /// Creates file storage for the given file.
    ///
    /// Nothing is created yet: the file and its directory come into being when definitions are saved, and the
    /// file of the record when a record is saved.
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
        guard let document = try contents(of: fileURL) else {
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
    /// The file of the record is not touched.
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

    /// Returns the record of picks of the file ``pickRecordURL``.
    ///
    /// - Returns: The bytes of the file, or `nil` when the file does not exist.
    /// - Throws: A ``StorageFailure`` that names the file when it cannot be read.
    public func loadPickRecord() throws(StorageFailure) -> Data? {
        try contents(of: pickRecordURL)
    }

    /// Writes the record of picks to the file ``pickRecordURL``, in the place of what the file holds, or
    /// removes that file.
    ///
    /// The directory of the file is created when it does not exist. The file is written beside its place and
    /// moved there in one step, so it holds the old record or the new one, and never a part of one. The file
    /// of the definitions document is not touched.
    ///
    /// - Parameter record: The bytes of the record, or `nil` to remove the file. Removing a file that does
    ///   not exist succeeds.
    /// - Throws: A ``StorageFailure`` that names the file when it cannot be written or removed.
    public func savePickRecord(_ record: Data?) throws(StorageFailure) {
        guard let record else {
            try removePickRecord()
            return
        }
        let file = pickRecordURL
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try record.write(to: file, options: .atomic)
        } catch {
            let message = "The record of picks cannot be saved to the file '\(file.path)'. \(error.localizedDescription)"
            throw StorageFailure(message, file: file)
        }
    }

    /// Removes the file of the record. A file that does not exist is removed already.
    private func removePickRecord() throws(StorageFailure) {
        let file = pickRecordURL
        do {
            try FileManager.default.removeItem(at: file)
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return
        } catch {
            let message = "The record of picks in the file '\(file.path)' cannot be removed. \(error.localizedDescription)"
            throw StorageFailure(message, file: file)
        }
    }

    /// Returns the bytes of the file, or `nil` when the file does not exist.
    private func contents(of file: URL) throws(StorageFailure) -> Data? {
        do {
            return try Data(contentsOf: file)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        } catch {
            let message = "The file '\(file.path)' cannot be read. \(error.localizedDescription)"
            throw StorageFailure(message, file: file)
        }
    }
}
