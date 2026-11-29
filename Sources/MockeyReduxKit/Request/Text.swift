import Foundation

/// Text is compared and taken apart here as Mockey Redux does it: code unit by code unit, and not by grapheme.
/// A precomposed `é` and an `e` with a combining accent are therefore two different texts.
extension String {
    /// Creates the text that the bytes are in UTF-8. Bytes that are no UTF-8 become the replacement
    /// character, one for each sequence of bytes that is not well formed.
    init(lossyUTF8 bytes: some Sequence<UInt8>) {
        if let text = String(bytes: bytes, encoding: .utf8) {
            self = text
            return
        }
        var scalars = String.UnicodeScalarView()
        var decoder = UTF8()
        var iterator = bytes.makeIterator()
        var hasInput = true
        while hasInput {
            switch decoder.decode(&iterator) {
            case .scalarValue(let scalar):
                scalars.append(scalar)
            case .error:
                scalars.append("\u{FFFD}")
            case .emptyInput:
                hasInput = false
            }
        }
        self = String(scalars)
    }

    /// Returns whether the text holds the given text. Every text holds the empty text.
    func holds(_ text: String) -> Bool {
        text.isEmpty || range(of: text, options: .literal) != nil
    }

    /// Returns whether the two texts are the same without regard to letter case.
    func equalsIgnoringCase(_ other: String) -> Bool {
        compare(other, options: [.caseInsensitive, .literal]) == .orderedSame
    }

    /// The text without the whitespace around it, where whitespace is a space and every control character
    /// below it.
    var trimmingSpaceAndControl: String {
        let scalars = unicodeScalars
        guard let first = scalars.firstIndex(where: { $0.isSpaceOrControl == false }),
              let last = scalars.lastIndex(where: { $0.isSpaceOrControl == false })
        else {
            return ""
        }
        return String(scalars[first...last])
    }

    /// Whether the text is empty or holds nothing but spaces and the control characters below them.
    var isSpaceAndControlOnly: Bool {
        unicodeScalars.allSatisfy(\.isSpaceOrControl)
    }

    /// Returns the parts of the text that the separator divides it into. A text without the separator is
    /// one part, and there is an empty part where nothing stands before, between, or after separators.
    func parts(separatedBy separator: Unicode.Scalar) -> [String] {
        unicodeScalars.split(separator: separator, omittingEmptySubsequences: false).map { String($0) }
    }

    /// Returns what stands before the first occurrence of the separator, and what stands after it. A text
    /// without the separator stands before it as a whole, and nothing stands after it.
    func divided(atFirst separator: Unicode.Scalar) -> (before: String, after: String?) {
        let scalars = unicodeScalars
        guard let index = scalars.firstIndex(of: separator) else {
            return (self, nil)
        }
        return (String(scalars[..<index]), String(scalars[scalars.index(after: index)...]))
    }
}

extension Unicode.Scalar {
    /// Whether the scalar is a space or a control character below it.
    var isSpaceOrControl: Bool {
        value <= 0x20
    }
}
