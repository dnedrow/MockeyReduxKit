extension Definitions: Codable {
    enum CodingKeys: String, CodingKey, CaseIterable {
        case formatVersion
        case services
        case plans
        case twists
        case settings
    }

    /// Creates the definitions of the definitions document that the decoder is at.
    ///
    /// The format version is looked at before anything else, so a document of a newer format is refused for
    /// its version and not for a member that only the newer format has.
    public init(from decoder: any Decoder) throws {
        try Self.requireSupportedFormatVersion(of: decoder)
        let reader = try MemberReader<CodingKeys>(decoder)
        try self.init(
            services: reader.value(.services, default: []),
            plans: reader.value(.plans, default: []),
            twists: reader.value(.twists, default: []),
            settings: reader.value(.settings, default: Settings())
        )
    }

    /// Writes the definitions as a definitions document: the format version, and after it every member that
    /// differs from its default value.
    public func encode(to encoder: any Encoder) throws {
        var writer = MemberWriter<CodingKeys>(encoder)
        try writer.write(DefinitionsDocument.formatVersion, as: .formatVersion)
        try writer.write(services, as: .services, unless: [])
        try writer.write(plans, as: .plans, unless: [])
        try writer.write(twists, as: .twists, unless: [])
        try writer.write(settings, as: .settings, unless: Settings())
    }

    /// Makes sure that the document that the decoder is at has a format version that is read. A document
    /// that states no version is a document of the first one.
    private static func requireSupportedFormatVersion(of decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try? container.decodeIfPresent(Int.self, forKey: .formatVersion) ?? 1
        guard let version, version >= 1 else {
            let path = decoder.codingPath + [CodingKeys.formatVersion]
            throw DocumentFault.invalidValue(
                path: path.memberPath,
                reason: "The format version is a whole number of at least 1."
            )
        }
        let supported = DefinitionsDocument.supportedFormatVersions
        guard supported.contains(version) else {
            throw DocumentFault.unsupportedFormatVersion(found: version, supported: supported)
        }
    }
}
