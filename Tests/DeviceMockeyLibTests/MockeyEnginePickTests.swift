import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of the specification `request-handling` in which a pick changes how a service answers. An
/// engine follows a pick as it follows a plan: the pick counts for the requests that are handed to the
/// engine after the pick reported success, and so does taking the picks back.
struct MockeyEnginePickTests {
    /// A request for the service `Customers`.
    private static let customer = "https://api.example.com/customers/7"

    private let clock = ContinuousClock()
    private let customers: ServiceID
    private let gold: ScenarioID

    init() throws {
        customers = try Picking.customers()
        gold = try Picking.scenario("gold")
    }

    /// Returns the definitions of the tests: the given plans, and the static-mode services `Customers` with
    /// the default scenario `silver` and `Orders` with the default scenario `ok`. Neither has a delay.
    private func definitions(plans: [Plan] = []) throws -> Definitions {
        try Definitions(
            services: [Planned.customers(mode: .static, delay: 0), Planned.orders(mode: .static, delay: 0)],
            plans: plans
        )
    }

    /// Returns a store that starts with the definitions of the tests.
    private func store(plans: [Plan] = []) throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(definitions(plans: plans)))
    }

    /// Returns the result of a request for `Customers` under definitions that hold the given service alone.
    private static func result(for service: Service) async throws -> HandledRequest {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: [service])))
        return try await MockeyEngine(store: store).handle(.to(customer))
    }

    @Test func aRequestAfterAPickIsAnsweredByTheScenarioThatWasPicked() async throws {
        let store = try store()
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        let before = try await engine.handle(request)
        #expect(before.responseMode == .static)
        #expect(before.scenario?.name == "silver")

        try await store.pickDefaultScenario(gold, for: customers)

        let result = try await engine.handle(request)
        #expect(result.outcome == .scenarioServed)
        #expect(result.scenario?.name == "gold")
        #expect(result.response == MockResponse(statusCode: 200, body: Data("gold".utf8)))
    }

    @Test func theFirstRequestAfterAStartWithAPickIsAnsweredByTheScenarioThatWasPicked() async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let picking = try DefinitionStore(storage: storage)
        try await picking.importDocument(DefinitionsDocument.data(for: definitions()))
        try await picking.pickDefaultScenario(gold, for: customers)
        #expect(try storage.load().services.first?.defaultScenarioID?.rawValue == "scn-silver")

        let engine = try MockeyEngine(store: DefinitionStore(storage: storage))
        let result = try await engine.handle(.to(Self.customer))

        #expect(result.outcome == .scenarioServed)
        #expect(result.scenario?.name == "gold")
        #expect(try result.response?.text == "gold")
    }

    @Test func aRequestAfterThePicksWereTakenBackIsAnsweredAsBeforeThePick() async throws {
        let store = try store()
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        let before = try await engine.handle(request)
        try await store.pickDefaultScenario(gold, for: customers)
        #expect(try await engine.handle(request).scenario?.name == "gold")

        try await store.resetPicks()

        let result = try await engine.handle(request)
        #expect(result == before)
        #expect(result.scenario?.name == "silver")
    }

    @Test func aRequestAfterAPickPutItsServiceIntoProxyModeIsNotAnswered() async throws {
        let store = try store()
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        #expect(try await engine.handle(request).outcome == .scenarioServed)

        try await store.pickResponseMode(.proxy, for: customers)

        let result = try await engine.handle(request)
        #expect(result.response == nil)
        #expect(result.outcome == .serviceForwards)
        #expect(result.forwardURL == Self.customer)
        #expect(result.responseMode == .proxy)
    }

    @Test func aRequestAfterAPlanWasPickedIsAnsweredByTheScenarioThatThePlanNames() async throws {
        let plan = try Mock.plan("Gold", items: [Planned.goldItem])
        let store = try store(plans: [plan])
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        #expect(try await engine.handle(request).scenario?.name == "silver")

        try await store.pickPlan(named: "Gold")

        #expect(try await engine.handle(request).scenario?.name == "gold")
    }

    @Test func aPickChangesTheAnswersOfItsServiceOnly() async throws {
        let store = try store()
        let engine = MockeyEngine(store: store)
        let order = try MockRequest.to("https://api.example.com/orders")
        let before = try await engine.handle(order)

        try await store.pickDefaultScenario(gold, for: customers)

        #expect(try await engine.handle(order) == before)
        #expect(before.scenario?.name == "ok")
    }

    @Test func aPickThatFailsLeavesTheAnswersAsTheyWere() async throws {
        let store = try store()
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        let before = try await engine.handle(request)

        await #expect(throws: ScenarioNotFound.self) {
            try await store.pickDefaultScenario(.named("scn-ok"), for: customers)
        }

        #expect(try await engine.handle(request) == before)
    }

    @Test func everyEngineOfAStoreHandlesRequestsUnderAPickThatWasMade() async throws {
        let store = try store()
        let early = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        #expect(try await early.handle(request).scenario?.name == "silver")

        try await store.pickDefaultScenario(gold, for: customers)
        let late = MockeyEngine(store: store)

        #expect(try await early.handle(request).scenario?.name == "gold")
        #expect(try await late.handle(request).scenario?.name == "gold")
    }

    @Test func theResponseWaitsForTheDelayThatWasPicked() async throws {
        let store = try store()
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        try await store.pickDelay(milliseconds: 300, for: customers)

        let start = clock.now
        let result = try await engine.handle(request)
        let elapsed = start.duration(to: clock.now)

        #expect(result.scenario?.name == "silver")
        #expect(elapsed >= .milliseconds(300))
    }

    @Test func handlingRequestsAfterAPickChangesNoDefinitionsAndSavesNothing() async throws {
        let stated = try definitions()
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        let engine = MockeyEngine(store: store)
        try await store.pickResponseMode(.proxy, for: customers)
        let picked = await store.definitions
        let record = storage.record

        for url in [Self.customer, "https://api.example.com/orders", "https://api.example.com/refunds"] {
            _ = try await engine.handle(.to(url))
        }

        #expect(await store.definitions == picked)
        #expect(picked != stated)
        #expect(storage.saves.isEmpty)
        #expect(storage.recordSaves.count == 1)
        #expect(storage.record == record)
        #expect(storage.held == stated)
    }

    @Test func everyResultWhilePlansArePickedIsThatOfOnePlan() async throws {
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
        let request = try MockRequest.to(Self.customer)

        let seen = try await withThrowingTaskGroup(of: Set<HandledRequest>.self) { group in
            group.addTask {
                for round in 0..<400 {
                    try await store.pickPlan(named: round.isMultiple(of: 2) ? "Away" : "Gold")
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
