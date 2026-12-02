/// A document keeps its designations as it states them, also the ones that name nothing. What a designation
/// that names nothing means is said here.
extension Service {
    /// The mode in which the service is handled. Without scenarios that is proxy, whatever its response mode
    /// is.
    public var effectiveResponseMode: ResponseMode {
        scenarios.isEmpty ? .proxy : responseMode
    }

    /// The default scenario of the service: the scenario that the service designates. When that is none of
    /// the scenarios of the service, the first scenario is the default scenario. Only a service without
    /// scenarios has none.
    ///
    /// - Complexity: O(*n*), where *n* is the number of scenarios of the service.
    public var defaultScenario: Scenario? {
        scenarios.first { $0.id == defaultScenarioID } ?? scenarios.first
    }

    /// The error scenario of the service: the scenario that the service designates, or `nil` when the service
    /// designates none, or one that is none of its scenarios.
    ///
    /// - Complexity: O(*n*), where *n* is the number of scenarios of the service.
    public var errorScenario: Scenario? {
        errorScenarioID.flatMap { designated in
            scenarios.first { $0.id == designated }
        }
    }
}

extension Definitions {
    /// The universal error scenario: the scenario that the settings designate, or `nil` when they designate
    /// none, or a scenario or a service that the definitions do not hold.
    var universalErrorScenario: Scenario? {
        settings.universalErrorScenario.flatMap { designated in
            services.first { $0.id == designated.serviceID }?.scenarios.first { $0.id == designated.scenarioID }
        }
    }

    /// Returns the scenario that answers a request to the service when no scenario of the service matches it:
    /// the error scenario of the service, or else the universal error scenario. Returns `nil` when neither
    /// counts.
    func errorScenario(for service: Service) -> Scenario? {
        service.errorScenario ?? universalErrorScenario
    }
}
