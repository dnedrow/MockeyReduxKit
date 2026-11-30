/// A response that a service can give.
public struct Scenario: Hashable, Sendable {
    /// The identifier of the scenario.
    public let id: ScenarioID

    /// The name of the scenario.
    public let name: String

    /// The body of the response.
    public let responseBody: String

    /// The HTTP status code of the response.
    public let statusCode: Int

    /// The headers of the response, in the order in which they are sent.
    public let headers: [Header]

    /// What a request must contain for the scenario to answer it in dynamic mode.
    public let matchCriterion: MatchCriterion

    /// The HTTP method that the scenario is restricted to, or `nil` when it accepts every method.
    public let methodRestriction: String?

    /// The delay of the response in milliseconds. A delay of 0 leaves the delay to the service.
    public let delayMillis: Int

    /// The tags of the scenario.
    public let tags: Tags

    /// Creates a scenario.
    ///
    /// - Parameters:
    ///   - id: The identifier of the scenario.
    ///   - name: The name of the scenario.
    ///   - responseBody: The body of the response.
    ///   - statusCode: The HTTP status code of the response.
    ///   - headers: The headers of the response, in the order in which they are sent.
    ///   - matchCriterion: What a request must contain for the scenario to answer it in dynamic mode.
    ///   - methodRestriction: The HTTP method that the scenario is restricted to, or `nil` for every method.
    ///   - delayMillis: The delay of the response in milliseconds.
    ///   - tags: The tags of the scenario.
    public init(
        id: ScenarioID,
        name: String,
        responseBody: String = "",
        statusCode: Int = 200,
        headers: [Header] = [],
        matchCriterion: MatchCriterion = .none,
        methodRestriction: String? = nil,
        delayMillis: Int = 0,
        tags: Tags = .empty
    ) {
        self.id = id
        self.name = name
        self.responseBody = responseBody
        self.statusCode = statusCode
        self.headers = headers
        self.matchCriterion = matchCriterion
        self.methodRestriction = methodRestriction
        self.delayMillis = delayMillis
        self.tags = tags
    }
}

/// One header of a request or of a response.
///
/// A list of headers keeps its order, and it can hold a name more than once.
public struct Header: Hashable, Sendable {
    /// The name of the header.
    public let name: String

    /// The value of the header.
    public let value: String

    /// Creates a header.
    ///
    /// - Parameters:
    ///   - name: The name of the header.
    ///   - value: The value of the header.
    public init(name: String, value: String) {
        self.name = name
        self.value = value
    }
}

/// What a request must contain for a scenario to answer it in dynamic mode.
public enum MatchCriterion: Hashable, Sendable {
    /// No criterion: the scenario is never selected in dynamic mode.
    case none

    /// The request must contain the text.
    case text(NonBlankText)

    /// The request must satisfy a rule set.
    ///
    /// `source` is the JSON text of the rule set exactly as it was entered, which can be a text that is no
    /// well-formed rule set.
    case rules(source: String)
}
