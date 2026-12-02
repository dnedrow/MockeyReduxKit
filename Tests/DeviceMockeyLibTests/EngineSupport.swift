import DeviceMockeyLib
import Foundation
import Testing

/// Definitions for the tests of routing, of scenario responses, and of the engine.
enum Mock {
    /// Returns a scenario whose identifier is `scn-` followed by its name, unless another one is given.
    static func scenario(
        _ name: String,
        id: String? = nil,
        body: String = "",
        status: Int = 200,
        headers: [Header] = [],
        criterion: MatchCriterion = .none,
        method: String? = nil,
        delay: Int = 0
    ) throws -> Scenario {
        try Scenario(
            id: .named(id ?? "scn-\(name)"),
            name: name,
            responseBody: body,
            statusCode: status,
            headers: headers,
            matchCriterion: criterion,
            methodRestriction: method,
            delayMillis: delay
        )
    }

    /// Returns a service whose identifier is `svc-` followed by its name. The names of its default scenario
    /// and of its error scenario stand for the identifiers that `scenario` gives scenarios of those names.
    static func service(
        _ name: String,
        mockURL: String = "",
        realURLs: [String] = [],
        mode: ResponseMode = .static,
        delay: Int = 0,
        scenarios: [Scenario] = [],
        defaultScenario: String? = nil,
        errorScenario: String? = nil
    ) throws -> Service {
        try Service(
            id: .named("svc-\(name)"),
            name: name,
            mockURL: mockURL,
            realURLs: realURLs,
            responseMode: mode,
            delayMillis: delay,
            scenarios: scenarios,
            defaultScenarioID: defaultScenario.map { try .named("scn-\($0)") },
            errorScenarioID: errorScenario.map { try .named("scn-\($0)") }
        )
    }

    /// Returns a plan whose identifier is `plan-` followed by its name, unless another one is given.
    static func plan(_ name: String, id: String? = nil, items: [PlanItem] = []) throws -> Plan {
        try Plan(id: .named(id ?? "plan-\(name)"), name: name, items: items)
    }

    /// Returns a twist configuration with the given pairs, each an origination text and a destination text.
    static func twist(_ pairs: KeyValuePairs<String, String>, id: String = "twist-1") throws -> TwistConfiguration {
        try TwistConfiguration(
            id: .named(id),
            name: id,
            pairs: pairs.map { TwistPair(origination: $0.key, destination: $0.value) }
        )
    }

    /// Returns definitions with the given services, in which a twist configuration with the given pairs is
    /// enabled.
    static func twisting(_ pairs: KeyValuePairs<String, String>, services: [Service] = []) throws -> Definitions {
        let twist = try twist(pairs)
        return Definitions(services: services, twists: [twist], settings: Settings(enabledTwistID: twist.id))
    }
}

extension MatchCriterion {
    /// Returns the text criterion with the given text, which a test knows not to be blank.
    static func containing(_ text: String) throws -> MatchCriterion {
        try .text(.holding(text))
    }
}
