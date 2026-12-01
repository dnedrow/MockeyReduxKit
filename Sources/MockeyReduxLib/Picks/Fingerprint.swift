import CryptoKit
import Foundation

extension Definitions {
    /// Returns the fingerprint of these definitions: the SHA-256 digest, in hexadecimal, of the definitions
    /// document that holds them.
    ///
    /// Equal definitions give the same document, byte for byte, so they give the same fingerprint, whatever a
    /// storage keeps them in. The record of picks states the fingerprint of the definitions that its picks
    /// were made for, and it counts for no other definitions.
    ///
    /// - Returns: The digest as 64 hexadecimal digits in lower case.
    /// - Throws: The error of the JSON encoder when it cannot write the definitions.
    func fingerprint() throws -> String {
        let document = try DefinitionsDocument.data(for: self)
        return SHA256.hash(data: document).map { String(format: "%02x", $0) }.joined()
    }
}
