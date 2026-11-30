import Foundation

/// Reads and writes definitions documents, the JSON texts in which Mockey Redux exports its definitions.
public enum DefinitionsDocument {
    /// The format version of the documents that are written.
    public static let formatVersion = 1

    /// The format versions of the documents that are read.
    public static let supportedFormatVersions = 1...formatVersion

    /// Returns the definitions that a definitions document holds.
    ///
    /// A member that the document leaves out has its default value. A document that has something wrong with
    /// it is refused as a whole: nothing of it is read.
    ///
    /// - Parameter document: The bytes of the document, which is JSON in UTF-8.
    /// - Returns: The definitions of the document.
    /// - Throws: The ``DocumentFault`` that says what is wrong with a document that is refused.
    public static func definitions(from document: Data) throws(DocumentFault) -> Definitions {
        let json = withoutByteOrderMark(document)
        guard SurrogateScan.findsHalfOfAPair(in: json) == false else {
            throw .halfSurrogatePair
        }
        do {
            return try JSONDecoder().decode(Definitions.self, from: json)
        } catch let fault as DocumentFault {
            throw fault
        } catch let failure as DecodingError {
            throw DocumentFault(failure)
        } catch {
            throw .invalidValue(path: "", reason: String(describing: error))
        }
    }

    /// Returns the definitions document that holds the given definitions.
    ///
    /// The document states the format version and every member that differs from its default value. Equal
    /// definitions always give the same bytes.
    ///
    /// - Parameter definitions: The definitions to write.
    /// - Returns: The bytes of the document, which is JSON in UTF-8 and ends with a line feed.
    /// - Throws: The error of the JSON encoder when it cannot write the definitions.
    public static func data(for definitions: Definitions) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(definitions) + Data("\n".utf8)
    }

    /// Returns the document without the byte order mark of UTF-8 that it can begin with.
    private static func withoutByteOrderMark(_ document: Data) -> Data {
        let mark: [UInt8] = [0xEF, 0xBB, 0xBF]
        return document.starts(with: mark) ? Data(document.dropFirst(mark.count)) : document
    }
}
