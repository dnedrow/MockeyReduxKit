import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of the specification `request-handling` in which a plan changes how a service answers. An
/// engine follows a plan as it follows an import: the plan counts for the requests that are handed to the
/// engine after the plan was applied.
struct MockeyEnginePlanTests {
    /// A request for the service `Customers`.
    private static let customer = "https://api.example.com/customers/7"

    /// A request for the service `Orders`.
    private static let order = "https://api.example.com/orders"

    private let clock = ContinuousClock()

    /// Returns the definitions of the tests: the given plans, and the static-mode services `Customers` with
    /// the default scenario `silver` and `Orders` with the default scenario `ok`. Neither service has a
    /// delay, unless one is given for `Customers`.
    private func definitions(
        plans: [Plan],
        defaultPlan: String? = nil,
        customersDelay: Int = 0
    ) throws -> Definitions {
        try Definitions(
            services: [
                Planned.customers(mode: .static, delay: customersDelay),
                Planned.orders(mode: .static, delay: 0)
            ],
            plans: plans,
            settings: Settings(defaultPlanID: defaultPlan.map { try .named($0) })
        )
    }

    /// Returns a store that starts with the given definitions.
    private func store(holding definitions: Definitions) throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(definitions))
    }

    /// Returns a plan with the given name and one item, which is for the service `Customers`.
    private func plan(
        _ name: String,
        scenario: String? = nil,
        mode: ResponseMode,
        delay: Int = 0
    ) throws -> Plan {
        let item = PlanItem(serviceName: "Customers", scenarioName: scenario, responseMode: mode, delayMillis: delay)
        return try Mock.plan(name, items: [item])
    }

    @Test func aRequestAfterAPlanIsAnsweredByTheScenarioThatThePlanNames() async throws {
        let store = try store(holding: definitions(plans: [plan("Gold", scenario: "gold", mode: .static)]))
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        let before = try await engine.handle(request)
        #expect(before.responseMode == .static)
        #expect(before.scenario?.name == "silver")

        try await store.applyPlan(named: "Gold")

        let result = try await engine.handle(request)
        #expect(result.outcome == .scenarioServed)
        #expect(result.scenario?.name == "gold")
        #expect(result.response == MockResponse(statusCode: 200, body: Data("gold".utf8)))
    }

    @Test func aRequestAfterAPlanPutItsServiceIntoProxyModeIsNotAnswered() async throws {
        let store = try store(holding: definitions(plans: [plan("Away", mode: .proxy)]))
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        #expect(try await engine.handle(request).outcome == .scenarioServed)

        try await store.applyPlan(named: "Away")

        let result = try await engine.handle(request)
        #expect(result.response == nil)
        #expect(result.outcome == .serviceForwards)
        #expect(result.forwardURL == Self.customer)
        #expect(result.responseMode == .proxy)
        #expect(result.scenario == nil)
        #expect(result.explanation == "The service 'Customers' is in proxy mode, so no scenario answers its requests.")
    }

    @Test func aPlanThatPutsAServiceIntoDynamicModeLetsTheRequestChooseTheScenario() async throws {
        let customers = try Handled.customers(scenarios: [Mock.scenario("silver", body: "silver"), Handled.known()])
        let dynamic = try plan("By request", mode: .dynamic)
        let store = try store(holding: Definitions(services: [customers], plans: [dynamic]))
        let engine = MockeyEngine(store: store)
        let known = try MockRequest.to("\(Self.customer)?q=known")
        #expect(try await engine.handle(known).scenario?.name == "silver")

        try await store.applyPlan(named: "By request")

        let matched = try await engine.handle(known)
        let unmatched = try await engine.handle(.to(Self.customer))
        #expect(matched.responseMode == .dynamic)
        #expect(matched.scenario?.name == "known")
        #expect(unmatched.outcome == .noScenarioMatched)
        #expect(unmatched.response?.statusCode == 404)
    }

    @Test func aPlanChangesTheAnswersOfTheServicesThatItNamesOnly() async throws {
        let store = try store(holding: definitions(plans: [plan("Gold", scenario: "gold", mode: .static)]))
        let engine = MockeyEngine(store: store)
        let order = try MockRequest.to(Self.order)
        let before = try await engine.handle(order)

        try await store.applyPlan(named: "Gold")

        #expect(try await engine.handle(order) == before)
        #expect(before.outcome == .scenarioServed)
        #expect(before.scenario?.name == "ok")
    }

    @Test func aPlanThatDoesNotExistLeavesTheAnswersAsTheyWere() async throws {
        let store = try store(holding: definitions(plans: [plan("Gold", scenario: "gold", mode: .static)]))
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        let before = try await engine.handle(request)

        await #expect(throws: PlanNotFound.self) {
            try await store.applyPlan(named: "Silver")
        }

        #expect(try await engine.handle(request) == before)
        #expect(before.scenario?.name == "silver")
    }

    @Test func everyEngineOfAStoreHandlesRequestsUnderAPlanThatWasApplied() async throws {
        let store = try store(holding: definitions(plans: [plan("Gold", scenario: "gold", mode: .static)]))
        let early = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        #expect(try await early.handle(request).scenario?.name == "silver")

        try await store.applyPlan(named: "Gold")
        let late = MockeyEngine(store: store)

        #expect(try await early.handle(request).scenario?.name == "gold")
        #expect(try await late.handle(request).scenario?.name == "gold")
    }

    @Test func aLaterPlanCountsForTheRequestsAfterIt() async throws {
        let gold = try plan("Gold", scenario: "gold", mode: .static)
        let silver = try plan("Silver", scenario: "silver", mode: .static)
        let store = try store(holding: definitions(plans: [gold, silver]))
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        var answers = [String]()

        for name in ["Gold", "Silver", "Gold", "Gold", "Silver"] {
            try await store.applyPlan(named: name)
            answers.append(try #require(try await engine.handle(request).response).text)
        }

        #expect(answers == ["gold", "silver", "gold", "gold", "silver"])
    }

    @Test func anEngineAnswersUnderTheDefaultPlanOfTheDefinitionsThatItsStoreLoaded() async throws {
        let stated = try definitions(plans: [plan("Gold", scenario: "gold", mode: .static)], defaultPlan: "plan-Gold")
        let request = try MockRequest.to(Self.customer)
        #expect(stated.services.first?.defaultScenarioID?.rawValue == "scn-silver")

        let started = try MockeyEngine(store: store(holding: stated))
        let importing = try DefinitionStore()
        let imported = MockeyEngine(store: importing)
        #expect(try await imported.handle(request).outcome == .noServiceMatched)
        try await importing.importDocument(DefinitionsDocument.data(for: stated))

        #expect(try await started.handle(request).scenario?.name == "gold")
        #expect(try await imported.handle(request).scenario?.name == "gold")
    }

    @Test func anImportAfterAPlanCountsForTheRequestsAfterIt() async throws {
        let stated = try definitions(plans: [plan("Gold", scenario: "gold", mode: .static)])
        let store = try store(holding: stated)
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        try await store.applyPlan(named: "Gold")
        #expect(try await engine.handle(request).scenario?.name == "gold")

        try await store.importDocument(DefinitionsDocument.data(for: stated))

        #expect(try await engine.handle(request).scenario?.name == "silver")
    }

    @Test func theResponseWaitsForTheDelayThatAPlanGaveToItsService() async throws {
        let slow = try plan("Slow", scenario: "gold", mode: .static, delay: 300)
        let store = try store(holding: definitions(plans: [slow]))
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        try await store.applyPlan(named: "Slow")

        let start = clock.now
        let result = try await engine.handle(request)
        let elapsed = start.duration(to: clock.now)

        #expect(result.scenario?.name == "gold")
        #expect(elapsed >= .milliseconds(300))
    }

    @Test func theResponseDoesNotWaitForADelayThatAPlanTookFromItsService() async throws {
        let fast = try plan("Fast", scenario: "gold", mode: .static, delay: 0)
        let store = try store(holding: definitions(plans: [fast], customersDelay: 5_000))
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to(Self.customer)
        try await store.applyPlan(named: "Fast")

        let start = clock.now
        let result = try await engine.handle(request)
        let elapsed = start.duration(to: clock.now)

        #expect(result.scenario?.name == "gold")
        #expect(elapsed < .milliseconds(5_000))
    }

    @Test func handlingRequestsAfterAPlanChangesNoDefinitionsAndSavesNothing() async throws {
        let stated = try definitions(plans: [plan("Away", mode: .proxy)])
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        let engine = MockeyEngine(store: store)
        try await store.applyPlan(named: "Away")
        let applied = await store.definitions

        for url in [Self.customer, Self.order, "https://api.example.com/refunds"] {
            _ = try await engine.handle(.to(url))
        }

        #expect(await store.definitions == applied)
        #expect(applied != stated)
        #expect(storage.saves.isEmpty)
        #expect(storage.held == stated)
    }
}
