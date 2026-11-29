extension TwistConfiguration: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case name
        case pairs
    }

    /// Creates the twist configuration that the decoder is at. Pairs that are left out are no pairs.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(
            id: reader.required(.id),
            name: reader.required(.name),
            pairs: reader.value(.pairs, default: [])
        )
    }

    /// Writes the twist configuration. Its pairs are left out when it has none.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(id, as: .id)
        try writer.write(name, as: .name)
        try writer.write(pairs, as: .pairs, unless: [])
    }
}

extension TwistPair: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case origination
        case destination
    }

    /// Creates the replacement that the decoder is at.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(origination: reader.required(.origination), destination: reader.required(.destination))
    }

    /// Writes the replacement.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(origination, as: .origination)
        try writer.write(destination, as: .destination)
    }
}
