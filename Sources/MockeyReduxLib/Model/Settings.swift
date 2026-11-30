/// The settings that belong to the definitions.
///
/// Each is `nil` when it is not set: no twist configuration is enabled, requests go to real services
/// directly, no universal error scenario is designated, and no plan is the default plan.
public struct Settings: Hashable, Sendable {
    /// The identifier of the twist configuration that is enabled.
    public let enabledTwistID: TwistID?

    /// The proxy through which requests to real services are sent.
    public let outboundProxy: OutboundProxy?

    /// The scenario that is designated as the universal error scenario.
    public let universalErrorScenario: ScenarioReference?

    /// The identifier of the plan that is the default plan. A definition store applies that plan whenever
    /// it loads definitions.
    public let defaultPlanID: PlanID?

    /// Creates settings.
    ///
    /// - Parameters:
    ///   - enabledTwistID: The identifier of the twist configuration that is enabled.
    ///   - outboundProxy: The proxy through which requests to real services are sent.
    ///   - universalErrorScenario: The scenario that is designated as the universal error scenario.
    ///   - defaultPlanID: The identifier of the plan that is the default plan.
    public init(
        enabledTwistID: TwistID? = nil,
        outboundProxy: OutboundProxy? = nil,
        universalErrorScenario: ScenarioReference? = nil,
        defaultPlanID: PlanID? = nil
    ) {
        self.enabledTwistID = enabledTwistID
        self.outboundProxy = outboundProxy
        self.universalErrorScenario = universalErrorScenario
        self.defaultPlanID = defaultPlanID
    }
}

/// The proxy through which requests to real services are sent while it is enabled.
public struct OutboundProxy: Hashable, Sendable {
    /// The URL of the proxy.
    public let url: String

    /// Whether requests to real services are sent through the proxy.
    public let isEnabled: Bool

    /// Creates the settings of an outbound proxy.
    ///
    /// - Parameters:
    ///   - url: The URL of the proxy.
    ///   - isEnabled: Whether requests to real services are sent through the proxy.
    public init(url: String, isEnabled: Bool = false) {
        self.url = url
        self.isEnabled = isEnabled
    }
}

/// Names one scenario among all services.
public struct ScenarioReference: Hashable, Sendable {
    /// The identifier of the service of the scenario.
    public let serviceID: ServiceID

    /// The identifier of the scenario.
    public let scenarioID: ScenarioID

    /// Creates a reference to a scenario.
    ///
    /// - Parameters:
    ///   - serviceID: The identifier of the service of the scenario.
    ///   - scenarioID: The identifier of the scenario.
    public init(serviceID: ServiceID, scenarioID: ScenarioID) {
        self.serviceID = serviceID
        self.scenarioID = scenarioID
    }
}
