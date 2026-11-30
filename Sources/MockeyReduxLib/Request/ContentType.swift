import Foundation

/// Reads the value of a `Content-Type` header.
enum ContentType {
    /// The media type of a body that is a URL-encoded form.
    static let form = "application/x-www-form-urlencoded"

    /// Returns the media type that the value names, in lower case and without its parameters, such as
    /// `text/plain` for `Text/Plain; charset=UTF-8`. Returns `nil` when the value names none.
    static func mediaType(of value: String?) -> String? {
        guard let value else {
            return nil
        }
        let mediaType = value.divided(atFirst: ";").before.trimmingCharacters(in: .whitespacesAndNewlines)
        return mediaType.isEmpty ? nil : mediaType.lowercased()
    }

    /// Returns the charset that the value declares with its `charset` parameter. Returns `nil` when the
    /// value declares none, or one that is not known.
    ///
    /// The parameter is found in any letter case, and its value can stand in quotes.
    static func encoding(of value: String?) -> String.Encoding? {
        let parameters = (value?.parts(separatedBy: ";") ?? []).dropFirst()
        let declared = parameters.first { parameter in
            let name = parameter.divided(atFirst: "=").before.trimmingCharacters(in: .whitespacesAndNewlines)
            return name.equalsIgnoringCase("charset")
        }
        guard let declared else {
            return nil
        }
        let name = (declared.divided(atFirst: "=").after ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return encoding(named: withoutQuotes(name))
    }

    /// Returns the charset with the given IANA name, or `nil` when no such charset is known.
    private static func encoding(named name: String) -> String.Encoding? {
        let encoding = CFStringConvertIANACharSetNameToEncoding(name as CFString)
        guard encoding != kCFStringEncodingInvalidId else {
            return nil
        }
        return String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(encoding))
    }

    /// Returns the text without the quotes around it, when it starts with one and ends with one.
    private static func withoutQuotes(_ text: String) -> String {
        guard text.count >= 2, text.hasPrefix("\""), text.hasSuffix("\"") else {
            return text
        }
        return String(text.dropFirst().dropLast())
    }
}
