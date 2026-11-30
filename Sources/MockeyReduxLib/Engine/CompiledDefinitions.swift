/// One value of the definitions with what is compiled from it: the routing table and the rule sets. A request
/// is handled under one such value, from its target to its result.
struct CompiledDefinitions {
    /// The definitions.
    let definitions: Definitions

    /// The URL patterns of the services of the definitions.
    let routes: RoutingTable

    /// The rule sets of the scenarios of the definitions.
    let ruleSets: RuleSets

    /// Compiles the URL patterns and reads the rule sets of the definitions.
    init(_ definitions: Definitions) {
        self.definitions = definitions
        routes = RoutingTable(definitions)
        ruleSets = RuleSets(definitions)
    }

    /// Handles the request under these definitions, and returns its result with the time that the result is
    /// held back. The function reads no clock and changes nothing.
    ///
    /// The request takes these steps:
    ///
    /// 1. The enabled twist configuration rewrites the target, which is the URL of the request without its
    ///    query string.
    /// 2. The request is routed to the service that the target reaches best. A request that reaches no service
    ///    is not answered.
    /// 3. The service answers in the mode in which it is handled. In proxy mode it does not answer. In static
    ///    mode its default scenario answers, and in dynamic mode the scenario that matches the request best.
    /// 4. The response waits for the delay of its scenario or of its service. A request that is not answered
    ///    waits for nothing.
    func handling(of request: MockRequest) -> Handling {
        let address = RequestAddress(request.url)
        let target = Target(definitions.twisted(address.text))
        guard let candidate = routes.route(target) else {
            let explanation = "No service matches the target '\(target.text)'."
            return unanswered(target, address, outcome: .noServiceMatched, explanation: explanation)
        }
        let service = candidate.service
        let answer: ScenarioAnswer? = switch service.effectiveResponseMode {
        case .proxy:
            nil
        case .static:
            .inStaticMode(of: service)
        case .dynamic:
            .inDynamicMode(
                of: service,
                variables: candidate.variables,
                request: RequestContent(request, address: address),
                definitions: definitions,
                ruleSets: ruleSets
            )
        }
        guard let answer else {
            let explanation = Self.forwards(service)
            return unanswered(target, address, outcome: .serviceForwards, service: service, explanation: explanation)
        }
        let result = HandledRequest(
            outcome: answer.outcome,
            answer: .response(answer.response()),
            target: target.text,
            service: service,
            responseMode: service.effectiveResponseMode,
            scenario: answer.scenario,
            explanation: answer.explanation
        )
        return Handling(result: result, delayMillis: ResponseDelay.milliseconds(of: service, scenario: answer.scenario))
    }

    /// Returns how a request is handled that the engine does not answer. The request is to be forwarded to its
    /// target after twisting, followed by its query string, and it waits for nothing.
    private func unanswered(
        _ target: Target,
        _ address: RequestAddress,
        outcome: HandledRequest.Outcome,
        service: Service? = nil,
        explanation: String
    ) -> Handling {
        let result = HandledRequest(
            outcome: outcome,
            answer: .forward(to: target.text + (address.query.map { "?\($0)" } ?? "")),
            target: target.text,
            service: service,
            responseMode: service?.effectiveResponseMode,
            scenario: nil,
            explanation: explanation
        )
        return Handling(result: result, delayMillis: 0)
    }

    /// Returns why the service forwards its requests: it is in proxy mode, or it is in another mode and has no
    /// scenario to answer with.
    private static func forwards(_ service: Service) -> String {
        if service.responseMode == .proxy {
            "The service '\(service.name)' is in proxy mode, so no scenario answers its requests."
        } else {
            "The service '\(service.name)' has no scenario, so it is handled in proxy mode."
        }
    }
}

/// Keeps what was compiled from the definitions of a store, for the revision that was last asked for. One
/// value of the definitions is compiled once, however many requests are handled under it.
struct CompilationCache {
    /// The revision that was last asked for, with what was compiled from its definitions.
    private var kept: (revision: Int, compiled: CompiledDefinitions)?

    /// Returns the definitions of the snapshot with what is compiled from them. They are compiled only when
    /// the snapshot is of another revision than the one that was last asked for.
    mutating func compiled(for snapshot: DefinitionsSnapshot) -> CompiledDefinitions {
        if let kept, kept.revision == snapshot.revision {
            return kept.compiled
        }
        let fresh = CompiledDefinitions(snapshot.definitions)
        kept = (snapshot.revision, fresh)
        return fresh
    }
}

/// How a request is handled: its result, and how long the result is held back.
struct Handling {
    /// The result of the request.
    let result: HandledRequest

    /// The time in milliseconds for which the result is held back before it is given.
    let delayMillis: Int
}

extension ScenarioAnswer {
    /// What became of a request that a service answered with its scenarios.
    fileprivate var outcome: HandledRequest.Outcome {
        switch self {
        case .scenarioServed:
            .scenarioServed
        case .errorScenarioServed:
            .errorScenarioServed
        case .noScenarioMatched:
            .noScenarioMatched
        }
    }

    /// Why the engine answered in the place of a scenario, or `nil` when a scenario answered.
    fileprivate var explanation: String? {
        if case .noScenarioMatched(let explanation) = self {
            explanation
        } else {
            nil
        }
    }
}
