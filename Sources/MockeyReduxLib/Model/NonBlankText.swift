/// A text that is not blank: it holds at least one character that is no whitespace.
public struct NonBlankText: RawRepresentable, Hashable, Sendable {
    /// The text.
    public let rawValue: String

    /// Creates a text that is not blank, or returns `nil` when the given text is blank.
    ///
    /// - Parameter rawValue: The text.
    public init?(rawValue: String) {
        guard rawValue.isBlank == false else { return nil }
        self.rawValue = rawValue
    }
}

extension String {
    /// Whether the text is empty or holds nothing but whitespace.
    var isBlank: Bool {
        allSatisfy(\.isWhitespace)
    }
}
