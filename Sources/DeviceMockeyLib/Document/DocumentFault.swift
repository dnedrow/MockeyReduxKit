import Foundation

/// What is wrong with a definitions document that was refused.
///
/// A path leads to a member in the form `services[0].scenarios[1].id`.
public enum DocumentFault: Error, Hashable, Sendable {
    /// The text is not JSON. `reason` says what the parser found.
    case notJSON(reason: String)

    /// The text is JSON, and it is no JSON object.
    case notAnObject

    /// The document has a format version that is newer than the versions that are read.
    case unsupportedFormatVersion(found: Int, supported: ClosedRange<Int>)

    /// The member at `path` must be there, and the document has no such member.
    case missingMember(path: String)

    /// The document has a member at `path` that a definitions document does not have.
    case unknownMember(path: String)

    /// The member at `path` holds a value that it cannot have. `reason` says why.
    case invalidValue(path: String, reason: String)

    /// A text of the document holds half of a surrogate pair, which is no character.
    case halfSurrogatePair
}

extension DocumentFault: CustomStringConvertible, LocalizedError {
    /// A sentence that says what is wrong with the document.
    public var description: String {
        switch self {
        case .notJSON(let reason):
            "The document is not JSON: \(reason)"
        case .notAnObject:
            "The document is not a JSON object."
        case .unsupportedFormatVersion(let found, let supported):
            "The document has the format version \(found), and this package reads \(Self.named(supported))."
        case .missingMember(let path):
            "The document has no member '\(path)', which must be there."
        case .unknownMember(let path):
            "The document has the member '\(path)', which a definitions document does not have."
        case .invalidValue(let path, let reason):
            "The member '\(path)' of the document holds a value that it cannot have: \(reason)"
        case .halfSurrogatePair:
            "A text of the document holds half of a surrogate pair, which is no character."
        }
    }

    /// A sentence that says what is wrong with the document.
    public var errorDescription: String? {
        description
    }

    /// Returns the format versions as a message names them.
    private static func named(_ versions: ClosedRange<Int>) -> String {
        if versions.lowerBound == versions.upperBound {
            "the format version \(versions.lowerBound) only"
        } else {
            "the format versions \(versions.lowerBound) to \(versions.upperBound)"
        }
    }
}

extension DocumentFault {
    /// Creates the fault that a failure of the JSON decoder stands for.
    init(_ failure: DecodingError) {
        switch failure {
        case .keyNotFound(let member, let context):
            self = .missingMember(path: (context.codingPath + [member]).memberPath)
        case .typeMismatch(_, let context) where context.codingPath.isEmpty,
             .valueNotFound(_, let context) where context.codingPath.isEmpty:
            self = .notAnObject
        case .dataCorrupted(let context) where context.codingPath.isEmpty:
            let parserMessage = (context.underlyingError as NSError?)?.userInfo[NSDebugDescriptionErrorKey] as? String
            self = .notJSON(reason: parserMessage ?? context.debugDescription)
        case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context):
            self = .invalidValue(path: context.codingPath.memberPath, reason: context.debugDescription)
        @unknown default:
            self = .invalidValue(path: "", reason: String(describing: failure))
        }
    }
}

extension [any CodingKey] {
    /// The path of a member in the form `services[0].scenarios[1].id`.
    var memberPath: String {
        reduce(into: "") { path, key in
            if let index = key.intValue {
                path += "[\(index)]"
            } else {
                path += path.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
    }
}
