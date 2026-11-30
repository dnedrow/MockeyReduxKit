extension Settings: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case enabledTwistID = "enabledTwistId"
        case outboundProxy
        case universalErrorScenario
        case defaultPlanID = "defaultPlanId"
    }

    /// Creates the settings that the decoder is at. A setting that is left out is not set.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(
            enabledTwistID: reader.optional(.enabledTwistID),
            outboundProxy: reader.optional(.outboundProxy),
            universalErrorScenario: reader.optional(.universalErrorScenario),
            defaultPlanID: reader.optional(.defaultPlanID)
        )
    }

    /// Writes the settings. A setting that is not set is left out.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.writeIfPresent(enabledTwistID, as: .enabledTwistID)
        try writer.writeIfPresent(outboundProxy, as: .outboundProxy)
        try writer.writeIfPresent(universalErrorScenario, as: .universalErrorScenario)
        try writer.writeIfPresent(defaultPlanID, as: .defaultPlanID)
    }
}

extension OutboundProxy: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case url
        case isEnabled = "enabled"
    }

    /// Creates the outbound proxy that the decoder is at. It is not enabled unless the document says so.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(url: reader.required(.url), isEnabled: reader.value(.isEnabled, default: false))
    }

    /// Writes the outbound proxy. Whether it is enabled is left out when it is not.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(url, as: .url)
        try writer.write(isEnabled, as: .isEnabled, unless: false)
    }
}

extension ScenarioReference: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case serviceID = "serviceId"
        case scenarioID = "scenarioId"
    }

    /// Creates the reference to a scenario that the decoder is at.
    public init(from decoder: any Decoder) throws {
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(serviceID: reader.required(.serviceID), scenarioID: reader.required(.scenarioID))
    }

    /// Writes the reference to a scenario.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(serviceID, as: .serviceID)
        try writer.write(scenarioID, as: .scenarioID)
    }
}
