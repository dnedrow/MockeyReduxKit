/// The tags of a service, a scenario, or a plan: words in lower case, without duplicates, in alphabetical order.
///
/// Tags can only be created normalized, so two values with the same tags are always equal.
public struct Tags: Hashable, Sendable {
    /// The tags, in alphabetical order.
    public let words: [String]

    /// No tags.
    public static let empty = Tags([String]())

    /// Whether there is no tag.
    public var isEmpty: Bool {
        words.isEmpty
    }

    /// Creates the tags that the given texts hold.
    ///
    /// Each text is split on whitespace, so one text can hold several tags. Letter case does not count: every
    /// tag is put in lower case, and a tag that occurs more than once is kept once.
    ///
    /// - Parameter texts: The texts that hold the tags.
    public init(_ texts: some Sequence<String>) {
        let words = texts.flatMap { $0.lowercased().split(whereSeparator: \.isWhitespace) }
        self.words = Set(words.map(String.init)).sorted()
    }
}
