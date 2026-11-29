/// How a service answers a request with its scenarios.
enum ScenarioAnswer: Equatable {
    /// The scenario answers the request, as the mode of its service has it: the default scenario in static
    /// mode, and the scenario that matches the request best in dynamic mode.
    case scenarioServed(Scenario)

    /// No scenario matches the request, and the scenario answers in the place of one: the error scenario of
    /// the service, or else the universal error scenario.
    case errorScenarioServed(Scenario)

    /// No scenario matches the request, and no error scenario counts. The request gets the status 404 and
    /// the explanation as plain text.
    case noScenarioMatched(explanation: String)

    /// The scenario that answers the request, or `nil` when none does.
    var scenario: Scenario? {
        switch self {
        case .scenarioServed(let scenario), .errorScenarioServed(let scenario):
            scenario
        case .noScenarioMatched:
            nil
        }
    }

    /// Returns the response that the request gets.
    func response() -> MockResponse {
        switch self {
        case .scenarioServed(let scenario), .errorScenarioServed(let scenario):
            scenario.response()
        case .noScenarioMatched(let explanation):
            .builtIn(statusCode: 404, explanation: explanation)
        }
    }
}

extension ScenarioAnswer {
    /// Returns how the service answers a request in static mode: with its default scenario, whatever the
    /// request holds, and whatever match criteria and method restrictions the scenarios of the service have.
    ///
    /// Only a service with a scenario answers in static mode: the answer is `nil` for a service without one,
    /// which is handled in proxy mode.
    static func inStaticMode(of service: Service) -> ScenarioAnswer? {
        service.defaultScenario.map { .scenarioServed($0) }
    }

    /// Returns how the service answers the request in dynamic mode. The variables are the values that routing
    /// captured for the variables of the URL pattern through which the request reaches the service.
    ///
    /// The scenario that matches the request best answers. When no scenario matches, these answer in its
    /// place, in this order:
    ///
    /// 1. The error scenario of the service.
    /// 2. The universal error scenario, which can be a scenario of another service.
    /// 3. The engine itself, with the status 404 and an explanation.
    ///
    /// An error scenario answers as any scenario does: with its status code, its headers, and its body.
    static func inDynamicMode(
        of service: Service,
        variables: [URLPattern.Variable],
        request: RequestContent,
        definitions: Definitions,
        ruleSets: RuleSets
    ) -> ScenarioAnswer {
        let matched = ScenarioMatching.bestMatch(
            of: service, variables: variables, request: request, ruleSets: ruleSets
        )
        if let matched {
            return .scenarioServed(matched)
        }
        if let error = definitions.errorScenario(for: service) {
            return .errorScenarioServed(error)
        }
        return .noScenarioMatched(explanation: noScenarioMatched(of: service))
    }

    /// Returns what the built-in response says for a request that no scenario of the service matches.
    private static func noScenarioMatched(of service: Service) -> String {
        "No scenario of the service '\(service.name)' matches the request, and no error scenario is defined: "
            + "the service has none, and there is no universal error scenario."
    }
}

/// Says how long a response is held back.
enum ResponseDelay {
    /// Returns how long the response to a request of the service is held back before it is given, in
    /// milliseconds. The scenario is the one that gives the response, or `nil` for a response that no scenario
    /// gives, such as the built-in response.
    ///
    /// The response of a scenario waits for the delay of that scenario when it is greater than 0. That delay
    /// takes the place of the delay of the service, whether it is the longer or the shorter one, and it counts
    /// for an error scenario as for any other. Every other response waits for the delay of the service. A
    /// delay that is not greater than 0 is none.
    static func milliseconds(of service: Service, scenario: Scenario?) -> Int {
        let ofScenario = scenario?.delayMillis ?? 0
        return ofScenario > 0 ? ofScenario : max(service.delayMillis, 0)
    }
}
