/// A named snapshot of the settings of several services, which can be applied to put them back into that state.
public struct Plan: Hashable, Sendable {
    /// The identifier of the plan.
    public let id: PlanID

    /// The name of the plan.
    public let name: String

    /// A description of the plan, or `nil` when it has none.
    public let description: String?

    /// The tags of the plan.
    public let tags: Tags

    /// The settings that the plan holds, one item for each service.
    public let items: [PlanItem]

    /// Creates a plan.
    ///
    /// - Parameters:
    ///   - id: The identifier of the plan.
    ///   - name: The name of the plan.
    ///   - description: A description of the plan.
    ///   - tags: The tags of the plan.
    ///   - items: The settings that the plan holds, one item for each service.
    public init(id: PlanID, name: String, description: String? = nil, tags: Tags = .empty, items: [PlanItem] = []) {
        self.id = id
        self.name = name
        self.description = description
        self.tags = tags
        self.items = items
    }
}

/// The settings that a plan holds for one service.
///
/// A plan refers to the service and to its default scenario by name.
public struct PlanItem: Hashable, Sendable {
    /// The name of the service.
    public let serviceName: String

    /// The name of the default scenario, or `nil` for a service that had none when the plan was saved.
    public let scenarioName: String?

    /// How the service answers a request.
    public let responseMode: ResponseMode

    /// The delay of a response in milliseconds.
    public let delayMillis: Int

    /// Creates the settings that a plan holds for one service.
    ///
    /// - Parameters:
    ///   - serviceName: The name of the service.
    ///   - scenarioName: The name of the default scenario.
    ///   - responseMode: How the service answers a request.
    ///   - delayMillis: The delay of a response in milliseconds.
    public init(
        serviceName: String,
        scenarioName: String? = nil,
        responseMode: ResponseMode = .proxy,
        delayMillis: Int = 0
    ) {
        self.serviceName = serviceName
        self.scenarioName = scenarioName
        self.responseMode = responseMode
        self.delayMillis = delayMillis
    }
}
