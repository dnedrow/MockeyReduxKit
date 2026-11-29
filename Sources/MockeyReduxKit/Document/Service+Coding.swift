extension Service: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case name
        case mockURL = "mockUrl"
        case description
        case realURLs = "realUrls"
        case defaultRealURLIndex = "defaultRealUrlIndex"
        case responseMode
        case delayMillis
        case tags
        case scenarios
        case defaultScenarioID = "defaultScenarioId"
        case errorScenarioID = "errorScenarioId"
        case requestRules
        case requestRulesEnabled
        case inspectorName
        case responseSchema
        case responseSchemaEnabled
    }

    /// Creates the service that the decoder is at. A member that is left out has its default value.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(
            id: reader.required(.id),
            name: reader.required(.name),
            mockURL: reader.required(.mockURL),
            description: reader.optional(.description),
            realURLs: reader.value(.realURLs, default: []),
            defaultRealURLIndex: reader.value(.defaultRealURLIndex, default: 0),
            responseMode: reader.value(.responseMode, default: .proxy),
            delayMillis: reader.value(.delayMillis, default: 0),
            tags: reader.value(.tags, default: .empty),
            scenarios: reader.value(.scenarios, default: []),
            defaultScenarioID: reader.optional(.defaultScenarioID),
            errorScenarioID: reader.optional(.errorScenarioID),
            requestRules: reader.optional(.requestRules),
            requestRulesEnabled: reader.value(.requestRulesEnabled, default: false),
            inspectorName: reader.optional(.inspectorName),
            responseSchema: reader.optional(.responseSchema),
            responseSchemaEnabled: reader.value(.responseSchemaEnabled, default: false)
        )
    }

    /// Writes the service. A member that has its default value is left out.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(id, as: .id)
        try writer.write(name, as: .name)
        try writer.write(mockURL, as: .mockURL)
        try writer.writeIfPresent(description, as: .description)
        try writer.write(realURLs, as: .realURLs, unless: [])
        try writer.write(defaultRealURLIndex, as: .defaultRealURLIndex, unless: 0)
        try writer.write(responseMode, as: .responseMode, unless: .proxy)
        try writer.write(delayMillis, as: .delayMillis, unless: 0)
        try writer.write(tags, as: .tags, unless: .empty)
        try writer.write(scenarios, as: .scenarios, unless: [])
        try writer.writeIfPresent(defaultScenarioID, as: .defaultScenarioID)
        try writer.writeIfPresent(errorScenarioID, as: .errorScenarioID)
        try writer.writeIfPresent(requestRules, as: .requestRules)
        try writer.write(requestRulesEnabled, as: .requestRulesEnabled, unless: false)
        try writer.writeIfPresent(inspectorName, as: .inspectorName)
        try writer.writeIfPresent(responseSchema, as: .responseSchema)
        try writer.write(responseSchemaEnabled, as: .responseSchemaEnabled, unless: false)
    }
}
