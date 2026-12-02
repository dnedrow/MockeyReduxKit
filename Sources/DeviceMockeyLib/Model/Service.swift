/// A mocked service.
///
/// `requestRules` and `responseSchema` are kept as the texts that were entered. Each takes effect only while
/// its enabled flag is on.
public struct Service: Hashable, Sendable {
    /// The identifier of the service.
    public let id: ServiceID

    /// The name of the service.
    public let name: String

    /// The URL pattern under which clients call the service.
    public let mockURL: String

    /// A description of the service, or `nil` when it has none.
    public let description: String?

    /// The URLs of the real service, in the order in which they were listed.
    public let realURLs: [String]

    /// The position in `realURLs` of the URL that is the default.
    public let defaultRealURLIndex: Int

    /// How the service answers a request.
    public let responseMode: ResponseMode

    /// The delay of a response in milliseconds.
    public let delayMillis: Int

    /// The tags of the service.
    public let tags: Tags

    /// The scenarios of the service, in the order in which they were created.
    public let scenarios: [Scenario]

    /// The identifier of the scenario that answers in static mode, or `nil` when none is designated.
    public let defaultScenarioID: ScenarioID?

    /// The identifier of the scenario that answers when the service fails, or `nil` when none is designated.
    public let errorScenarioID: ScenarioID?

    /// The JSON text of the rule set that inspects requests, exactly as it was entered, or `nil` without one.
    public let requestRules: String?

    /// Whether the request rules inspect requests.
    public let requestRulesEnabled: Bool

    /// The name of the inspector that checks requests with code, or `nil` when the service names none.
    public let inspectorName: String?

    /// The text of the JSON Schema for response bodies, exactly as it was entered, or `nil` without one.
    public let responseSchema: String?

    /// Whether the response schema is in effect.
    public let responseSchemaEnabled: Bool

    /// Creates a service.
    ///
    /// - Parameters:
    ///   - id: The identifier of the service.
    ///   - name: The name of the service.
    ///   - mockURL: The URL pattern under which clients call the service.
    ///   - description: A description of the service.
    ///   - realURLs: The URLs of the real service.
    ///   - defaultRealURLIndex: The position in `realURLs` of the URL that is the default.
    ///   - responseMode: How the service answers a request.
    ///   - delayMillis: The delay of a response in milliseconds.
    ///   - tags: The tags of the service.
    ///   - scenarios: The scenarios of the service, in the order in which they were created.
    ///   - defaultScenarioID: The identifier of the scenario that answers in static mode.
    ///   - errorScenarioID: The identifier of the scenario that answers when the service fails.
    ///   - requestRules: The JSON text of the rule set that inspects requests.
    ///   - requestRulesEnabled: Whether the request rules inspect requests.
    ///   - inspectorName: The name of the inspector that checks requests with code.
    ///   - responseSchema: The text of the JSON Schema for response bodies.
    ///   - responseSchemaEnabled: Whether the response schema is in effect.
    public init(
        id: ServiceID,
        name: String,
        mockURL: String,
        description: String? = nil,
        realURLs: [String] = [],
        defaultRealURLIndex: Int = 0,
        responseMode: ResponseMode = .proxy,
        delayMillis: Int = 0,
        tags: Tags = .empty,
        scenarios: [Scenario] = [],
        defaultScenarioID: ScenarioID? = nil,
        errorScenarioID: ScenarioID? = nil,
        requestRules: String? = nil,
        requestRulesEnabled: Bool = false,
        inspectorName: String? = nil,
        responseSchema: String? = nil,
        responseSchemaEnabled: Bool = false
    ) {
        self.id = id
        self.name = name
        self.mockURL = mockURL
        self.description = description
        self.realURLs = realURLs
        self.defaultRealURLIndex = defaultRealURLIndex
        self.responseMode = responseMode
        self.delayMillis = delayMillis
        self.tags = tags
        self.scenarios = scenarios
        self.defaultScenarioID = defaultScenarioID
        self.errorScenarioID = errorScenarioID
        self.requestRules = requestRules
        self.requestRulesEnabled = requestRulesEnabled
        self.inspectorName = inspectorName
        self.responseSchema = responseSchema
        self.responseSchemaEnabled = responseSchemaEnabled
    }
}

/// How a service answers a request.
public enum ResponseMode: String, Hashable, Sendable, CaseIterable {
    /// The request is forwarded to the real service.
    case proxy

    /// The default scenario of the service answers.
    case `static`

    /// The scenario that matches the request best answers.
    case dynamic
}
