@testable import DeviceMockeyLib
import Foundation
import Testing

extension Definitions {
    /// Returns how a `GET` request for the URL is handled under these definitions: its result, and the time
    /// in milliseconds for which the result is held back. Nothing waits.
    func handling(of url: String) throws -> Handling {
        try CompiledDefinitions(self).handling(of: .to(url))
    }

    /// Returns the result of a `GET` request for the URL under these definitions.
    func handled(_ url: String) throws -> HandledRequest {
        try handling(of: url).result
    }
}

extension MockResponse {
    /// The body as text in UTF-8, which a test knows it to be.
    var text: String {
        get throws {
            try #require(String(data: body, encoding: .utf8))
        }
    }
}

/// Services for the tests of handling. Each is reached through one real URL.
enum Handled {
    /// The real URL of the service `Customers`.
    static let customersURL = "https://api.example.com/customers/{id}"

    /// The real URL of the service `Orders`.
    static let ordersURL = "https://api.example.com/orders"

    /// A request for the service `Orders` that the scenario `known` does not match.
    static let unmatchedOrder = "https://api.example.com/orders?q=other"

    /// Returns a scenario with the name and the body `known`, which matches a request that contains `known`.
    static func known() throws -> Scenario {
        try Mock.scenario("known", body: "known", criterion: .containing("known"))
    }

    /// Returns the service `Customers` in the given mode, which is static mode unless another one is given.
    static func customers(
        mode: ResponseMode = .static,
        delay: Int = 0,
        scenarios: [Scenario] = [],
        defaultScenario: String? = nil
    ) throws -> Service {
        try Mock.service(
            "Customers",
            realURLs: [customersURL],
            mode: mode,
            delay: delay,
            scenarios: scenarios,
            defaultScenario: defaultScenario
        )
    }

    /// Returns the service `Orders` in dynamic mode with the scenario `known` and the given ones after it.
    static func orders(delay: Int = 0, and scenarios: [Scenario] = [], errorScenario: String? = nil) throws -> Service {
        try Mock.service(
            "Orders",
            realURLs: [ordersURL],
            mode: .dynamic,
            delay: delay,
            scenarios: [known()] + scenarios,
            errorScenario: errorScenario
        )
    }
}
