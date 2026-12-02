extension Plan: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case name
        case description
        case tags
        case items
    }

    /// Creates the plan that the decoder is at. A member that is left out has its default value.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(
            id: reader.required(.id),
            name: reader.required(.name),
            description: reader.optional(.description),
            tags: reader.value(.tags, default: .empty),
            items: reader.value(.items, default: [])
        )
    }

    /// Writes the plan. A member that has its default value is left out.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(id, as: .id)
        try writer.write(name, as: .name)
        try writer.writeIfPresent(description, as: .description)
        try writer.write(tags, as: .tags, unless: .empty)
        try writer.write(items, as: .items, unless: [])
    }
}

extension PlanItem: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case serviceName
        case scenarioName
        case responseMode
        case delayMillis
    }

    /// Creates the plan item that the decoder is at. A member that is left out has its default value.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(
            serviceName: reader.required(.serviceName),
            scenarioName: reader.optional(.scenarioName),
            responseMode: reader.value(.responseMode, default: .proxy),
            delayMillis: reader.value(.delayMillis, default: 0)
        )
    }

    /// Writes the plan item. A member that has its default value is left out.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(serviceName, as: .serviceName)
        try writer.writeIfPresent(scenarioName, as: .scenarioName)
        try writer.write(responseMode, as: .responseMode, unless: .proxy)
        try writer.write(delayMillis, as: .delayMillis, unless: 0)
    }
}
