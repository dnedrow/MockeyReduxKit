extension Scenario: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case name
        case responseBody
        case statusCode
        case headers
        case matchCriterion
        case methodRestriction
        case delayMillis
        case tags
    }

    /// Creates the scenario that the decoder is at. A member that is left out has its default value.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(
            id: reader.required(.id),
            name: reader.required(.name),
            responseBody: reader.value(.responseBody, default: ""),
            statusCode: reader.value(.statusCode, default: 200),
            headers: reader.value(.headers, default: []),
            matchCriterion: reader.value(.matchCriterion, default: .none),
            methodRestriction: reader.optional(.methodRestriction),
            delayMillis: reader.value(.delayMillis, default: 0),
            tags: reader.value(.tags, default: .empty)
        )
    }

    /// Writes the scenario. A member that has its default value is left out.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(id, as: .id)
        try writer.write(name, as: .name)
        try writer.write(responseBody, as: .responseBody, unless: "")
        try writer.write(statusCode, as: .statusCode, unless: 200)
        try writer.write(headers, as: .headers, unless: [])
        try writer.write(matchCriterion, as: .matchCriterion, unless: .none)
        try writer.writeIfPresent(methodRestriction, as: .methodRestriction)
        try writer.write(delayMillis, as: .delayMillis, unless: 0)
        try writer.write(tags, as: .tags, unless: .empty)
    }
}

extension Header: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case name
        case value
    }

    /// Creates the header that the decoder is at.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(name: reader.required(.name), value: reader.required(.value))
    }

    /// Writes the header.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(name, as: .name)
        try writer.write(value, as: .value)
    }
}

extension MatchCriterion: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case type
        case text
        case source
    }

    /// The values of the member `type`, which says what a criterion is.
    private enum Kind: String, Codable {
        case none
        case text
        case rules
    }

    /// Creates the criterion that the decoder is at. Its member `type` says which members it has besides.
    public init(from decoder: any Decoder) throws {
        let kind: Kind = try MemberReader<CodingKeys>(decoder).required(.type)
        switch kind {
        case .none:
            _ = try MemberReader<CodingKeys>(decoder, members: [.type])
            self = .none
        case .text:
            self = .text(try MemberReader<CodingKeys>(decoder, members: [.type, .text]).required(.text))
        case .rules:
            self = .rules(source: try MemberReader<CodingKeys>(decoder, members: [.type, .source]).required(.source))
        }
    }

    /// Writes the criterion with the member `type`, which says what it is.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        switch self {
        case .none:
            try writer.write(Kind.none, as: .type)
        case .text(let text):
            try writer.write(Kind.text, as: .type)
            try writer.write(text, as: .text)
        case .rules(let source):
            try writer.write(Kind.rules, as: .type)
            try writer.write(source, as: .source)
        }
    }
}
