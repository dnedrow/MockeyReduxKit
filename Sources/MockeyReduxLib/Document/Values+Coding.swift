extension Identifier: Codable {
    /// Creates the identifier that the decoder is at, which is a text that is not blank.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        guard let identifier = Self(rawValue: try container.decode(String.self)) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "An identifier is not blank.")
        }
        self = identifier
    }
}

extension NonBlankText: Codable {
    /// Creates the text that the decoder is at, which is not blank.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        guard let text = Self(rawValue: try container.decode(String.self)) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "The text is not blank.")
        }
        self = text
    }
}

extension Tags: Codable {
    /// Creates the tags that the list of texts holds that the decoder is at.
    public init(from decoder: any Decoder) throws {
        self.init(try decoder.singleValueContainer().decode([String].self))
    }

    /// Writes the tags as a list of words.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(words)
    }
}

extension ResponseMode: Codable {}
