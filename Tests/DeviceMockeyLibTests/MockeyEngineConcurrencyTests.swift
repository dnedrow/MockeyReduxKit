import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios "Requests during imports" and "Requests while plans are applied" of the specification
/// `request-handling`.
struct MockeyEngineConcurrencyTests {
    /// A request for the service `Customers`.
    private static let request = "https://api.example.com/customers/1"

    /// Returns a definitions document in which the default scenario of the static-mode service `Customers`
    /// has the status code, the header, and the body that are given.
    private static func document(status: Int, plan: String) throws -> Data {
        let header = Header(name: "X-Plan", value: plan)
        let scenario = try Mock.scenario("plan", body: plan, status: status, headers: [header])
        let service = try Mock.service(
            "Customers",
            realURLs: ["https://api.example.com/customers/{id}"],
            scenarios: [Mock.scenario("other"), scenario],
            defaultScenario: "plan"
        )
        return try DefinitionsDocument.data(for: Definitions(services: [service]))
    }

    /// Returns the result of the request under the definitions of the document and nothing else.
    private static func result(under document: Data) async throws -> HandledRequest {
        let store = try DefinitionStore()
        try await store.importDocument(document)
        return try await MockeyEngine(store: store).handle(.to(request))
    }

    @Test func everyResponseDuringImportsIsThatOfOneDocument() async throws {
        let silver = try Self.document(status: 200, plan: "silver")
        let gold = try Self.document(status: 201, plan: "gold")
        let store = try DefinitionStore()
        try await store.importDocument(silver)
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.request)

        let seen = try await withThrowingTaskGroup(of: Set<HandledRequest>.self) { group in
            group.addTask {
                for round in 0..<200 {
                    try await store.importDocument(round.isMultiple(of: 2) ? gold : silver)
                }
                return []
            }
            for _ in 0..<4 {
                group.addTask {
                    var seen = Set<HandledRequest>()
                    for _ in 0..<500 {
                        seen.insert(try await engine.handle(request))
                    }
                    return seen
                }
            }
            return try await group.reduce(into: Set<HandledRequest>()) { $0.formUnion($1) }
        }

        let whole = try await [Self.result(under: silver), Self.result(under: gold)]
        #expect(whole.map { $0.response?.statusCode } == [200, 201])
        #expect(try whole.map { try $0.response?.text } == ["silver", "gold"])
        #expect(seen.isEmpty == false)
        #expect(seen.isSubset(of: whole))
        #expect(try await engine.handle(request) == whole[0])
    }

    /// Returns the result of the request under definitions that hold the given service and nothing else.
    private static func result(for service: Service) async throws -> HandledRequest {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: [service])))
        return try await MockeyEngine(store: store).handle(.to(request))
    }

    @Test func everyResultWhilePlansAreAppliedIsThatOfOnePlan() async throws {
        let gold = try Mock.plan("Gold", items: [
            PlanItem(serviceName: "Customers", scenarioName: "gold", responseMode: .static)
        ])
        let away = try Mock.plan("Away", items: [
            PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .proxy)
        ])
        let customers = try Planned.customers(mode: .static, delay: 0, defaultScenario: "gold")
        let definitions = Definitions(services: [customers], plans: [gold, away])
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(definitions))
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.request)

        let seen = try await withThrowingTaskGroup(of: Set<HandledRequest>.self) { group in
            group.addTask {
                for round in 0..<400 {
                    try await store.applyPlan(named: round.isMultiple(of: 2) ? "Away" : "Gold")
                }
                return []
            }
            for _ in 0..<4 {
                group.addTask {
                    var seen = Set<HandledRequest>()
                    for _ in 0..<500 {
                        seen.insert(try await engine.handle(request))
                    }
                    return seen
                }
            }
            return try await group.reduce(into: Set<HandledRequest>()) { $0.formUnion($1) }
        }

        let served = try await Self.result(for: customers)
        let forwarded = try await Self.result(
            for: Planned.customers(mode: .proxy, delay: 0, defaultScenario: "silver")
        )
        #expect(try served.response?.text == "gold")
        #expect(forwarded.outcome == .serviceForwards)
        #expect(forwarded.response == nil)
        #expect(seen.isEmpty == false)
        #expect(seen.isSubset(of: [served, forwarded]))
        #expect(seen.contains { $0.scenario?.name == "silver" } == false)
        #expect(try await engine.handle(request) == served)
    }
}
