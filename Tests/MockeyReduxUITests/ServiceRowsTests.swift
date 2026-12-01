#if os(iOS)
import MockeyReduxLib
@testable import MockeyReduxUI
import Testing

/// The rows of the Services screen and of the Scenarios screen, and what the Service settings screen shows of
/// a service, for the specification `service-screens`.
///
/// The picks of every test are made with a store, as an app makes them.
struct ServiceRowsTests {
    private let customers: ServiceID
    private let orders: ServiceID

    init() throws {
        customers = try Sample.customersID()
        orders = try Sample.ordersID()
    }

    /// Returns the rows of a store that holds the services and the plans.
    private func rowsOf(_ services: [Service], plans: [Plan] = []) async throws -> Rows {
        try await Rows(Sample.store(Sample.definitions(services, plans: plans)).reading())
    }

    // The Services screen lists the services

    /// The scenario "Services in the order of the definitions".
    @Test func theServicesAreListedInTheOrderOfTheDefinitions() async throws {
        let rows = try await rowsOf([Sample.customers(), Sample.orders(), Sample.billing()])

        #expect(rows.services.map(\.name) == ["Customers", "Orders", "Billing"])
    }

    /// The scenario "Service with a default scenario and a delay".
    @Test func theRowOfAServiceShowsItsPatternItsModeItsDefaultScenarioAndItsDelay() async throws {
        let rows = try await rowsOf([Sample.customers(mode: .static, delay: 250, defaultScenario: "gold")])

        let row = try #require(rows.services.first)
        #expect(row.mockURL == "customer/{id}")
        #expect(row.mode == .static)
        #expect(row.defaultScenarioName == "gold")
        #expect(row.hasDelay)
        #expect(row.delayMillis == 250)
    }

    /// The scenario "Service without scenarios".
    @Test func theRowOfAServiceWithoutScenariosShowsTheProxyModeAndNoDefaultScenarioAndNoDelay() async throws {
        let rows = try await rowsOf([Sample.orders(mode: .static, delay: 0)])

        let row = try #require(rows.services.first)
        #expect(row.mode == .proxy)
        #expect(row.defaultScenarioName == nil)
        #expect(row.hasDelay == false)
    }

    @Test func theRowOfAServiceThatDesignatesNoDefaultScenarioShowsItsFirstScenario() async throws {
        let rows = try await rowsOf([Sample.customers(defaultScenario: nil)])

        #expect(rows.services.first?.defaultScenarioName == "silver")
    }

    @Test func theRowOfAServiceIsReadAsOneSentence() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers(mode: .static, delay: 250, defaultScenario: "gold")]))
        try await store.pickDelay(milliseconds: 250, for: customers)

        let row = try #require(await Rows(store.reading()).services.first)

        #expect(row.spokenText == "Customers, static mode, default scenario gold, delay 250 ms, has picks")
    }

    /// The scenario "Name of a definition" of `screen-style`: a row states a name as the definitions state
    /// it, whatever language the name is in.
    @Test func theRowOfAServiceStatesItsNameAsTheDefinitionsStateIt() async throws {
        let service = try Service(
            id: customers,
            name: "Kundenverzeichnis",
            mockURL: "kunden/{id}",
            scenarios: [Sample.scenario("Gold-Kunde")]
        )
        let rows = try await rowsOf([service])

        let row = try #require(rows.services.first)
        #expect(row.name == "Kundenverzeichnis")
        #expect(row.defaultScenarioName == "Gold-Kunde")
        #expect(row.spokenText.hasPrefix("Kundenverzeichnis, "))
        #expect(rows.detail(of: customers)?.name == "Kundenverzeichnis")
    }

    // A service with picks is marked

    /// The scenario "One service has a pick".
    @Test func aServiceWithAPickIsMarkedAndNoOtherService() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers(), Sample.orders()]))
        try await store.pickDelay(milliseconds: 500, for: orders)

        let rows = await Rows(store.reading())

        #expect(rows.services.map(\.name) == ["Customers", "Orders"])
        #expect(rows.services.map(\.hasPicks) == [false, true])
    }

    /// The scenario "The picks were taken back".
    @Test func noServiceIsMarkedAfterThePicksWereTakenBack() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers(), Sample.orders()]))
        try await store.pickDelay(milliseconds: 500, for: orders)
        try await store.resetPicks()

        let rows = await Rows(store.reading())

        #expect(rows.services.map(\.hasPicks) == [false, false])
    }

    // The Service settings screen shows one service

    /// The scenario "Service with everything".
    @Test func theDetailOfAServiceStatesWhatTheServiceHas() async throws {
        let service = try Service(
            id: customers,
            name: "Customers",
            mockURL: "customer/{id}",
            description: "Customer directory",
            realURLs: ["http://qa1.example.com/customers/{id}", "http://qa2.example.com/customers/{id}"],
            defaultRealURLIndex: 1,
            responseMode: .dynamic,
            delayMillis: 100,
            tags: Tags(["crm"]),
            scenarios: [Sample.scenario("silver"), Sample.scenario("gold")],
            defaultScenarioID: Sample.scenarioID("gold")
        )

        let detail = try #require(try await rowsOf([service]).detail(of: customers))

        #expect(detail.name == "Customers")
        #expect(detail.description == "Customer directory")
        #expect(detail.mockURL == "customer/{id}")
        #expect(detail.realURLs.map(\.url) == service.realURLs)
        #expect(detail.realURLs.map(\.isDefault) == [false, true])
        #expect(detail.tags == Tags(["crm"]))
        #expect(detail.responseMode.value == .dynamic)
        #expect(detail.handledMode == .dynamic)
        #expect(detail.defaultScenario?.value.name == "gold")
        #expect(detail.delay.value == 100)
        #expect(detail.hasScenarios)
        #expect(detail.scenariosRoute == .scenarios(customers))
    }

    /// The scenario "Service with a name and a mock URL pattern only".
    @Test func theDetailOfAServiceLeavesOutWhatTheServiceDoesNotHave() async throws {
        let detail = try #require(try await rowsOf([Sample.orders()]).detail(of: orders))

        #expect(detail.description == nil)
        #expect(detail.realURLs.isEmpty)
        #expect(detail.tags.isEmpty)
        #expect(detail.hasScenarios == false)
        #expect(detail.defaultScenario == nil)
        #expect(detail.responseMode.value == .static)
        #expect(detail.handledMode == .proxy)
    }

    /// The scenario "Service that designates no default scenario".
    @Test func theDefaultScenarioOfAServiceThatDesignatesNoneIsItsFirstScenario() async throws {
        let detail = try #require(try await rowsOf([Sample.customers(defaultScenario: nil)]).detail(of: customers))

        #expect(detail.defaultScenario?.value.name == "silver")
    }

    @Test func aRealURLThatOccursTwiceHasTwoRowsWithIdentitiesOfTheirOwn() async throws {
        let service = Service(id: customers, name: "Customers", mockURL: "customers", realURLs: ["http://a", "http://a"])

        let detail = try #require(try await rowsOf([service]).detail(of: customers))

        #expect(detail.realURLs.count == 2)
        #expect(Set(detail.realURLs.map(\.id)).count == 2)
        #expect(detail.realURLs.map(\.isDefault) == [true, false])
    }

    @Test func thereIsNoDetailForAnIdentifierThatNoServiceHas() async throws {
        #expect(try await rowsOf([Sample.customers()]).detail(of: orders) == nil)
    }

    // Picked settings are marked on the Service settings screen

    /// The scenario "One setting is picked".
    @Test func aPickedSettingIsMarkedAndNoOtherSetting() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers()]))
        try await store.pickDelay(milliseconds: 500, for: customers)

        let detail = try #require(await Rows(store.reading()).detail(of: customers))

        #expect(detail.delay.isPicked)
        #expect(detail.delay.value == 500)
        #expect(detail.responseMode.isPicked == false)
        #expect(detail.defaultScenario?.isPicked == false)
    }

    /// The scenario "A plan was picked".
    @Test func theSettingsOfAPickedPlanAreMarked() async throws {
        let item = PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .dynamic, delayMillis: 70)
        let plan = try Sample.errorPath(items: [item])
        let store = try Sample.store(Sample.definitions([Sample.customers(defaultScenario: "gold")], plans: [plan]))
        try await store.pickPlan(plan.id)

        let detail = try #require(await Rows(store.reading()).detail(of: customers))

        #expect(detail.responseMode.isPicked)
        #expect(detail.defaultScenario?.isPicked == true)
        #expect(detail.delay.isPicked)
        #expect(detail.responseMode.pickedBeforeAPlan == nil)
        #expect(detail.defaultScenario?.pickedBeforeAPlan == nil)
        #expect(detail.delay.pickedBeforeAPlan == nil)
    }

    // A picked setting that a plan changed

    /// The scenario "A plan was applied over a picked delay".
    @Test func aPickedDelayThatAPlanChangedShowsTheDelayOfTheDefinitionsAndStatesThePickedOne() async throws {
        let plan = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", delayMillis: 0)])
        let store = try Sample.store(Sample.definitions([Sample.customers()], plans: [plan]))
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.applyPlan(plan.id)

        let detail = try #require(await Rows(store.reading()).detail(of: customers))

        #expect(detail.delay.value == 0)
        #expect(detail.delay.isPicked)
        #expect(detail.delay.pickedBeforeAPlan == 500)
    }

    /// The scenario "The setting is picked again".
    @Test func aSettingThatIsPickedAgainStatesNothingAboutAPlan() async throws {
        let plan = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", delayMillis: 0)])
        let store = try Sample.store(Sample.definitions([Sample.customers()], plans: [plan]))
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.applyPlan(plan.id)
        try await store.pickDelay(milliseconds: 300, for: customers)

        let detail = try #require(await Rows(store.reading()).detail(of: customers))

        #expect(detail.delay.value == 300)
        #expect(detail.delay.isPicked)
        #expect(detail.delay.pickedBeforeAPlan == nil)
    }

    @Test func aPickedModeAndAPickedScenarioThatAPlanChangedStateThePickedValues() async throws {
        let item = PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .proxy)
        let plan = try Sample.errorPath(items: [item])
        let store = try Sample.store(Sample.definitions([Sample.customers()], plans: [plan]))
        try await store.pickResponseMode(.dynamic, for: customers)
        try await store.pickDefaultScenario(Sample.scenarioID("gold"), for: customers)
        try await store.applyPlan(plan.id)

        let detail = try #require(await Rows(store.reading()).detail(of: customers))

        #expect(detail.responseMode.value == .proxy)
        #expect(detail.responseMode.pickedBeforeAPlan == .dynamic)
        #expect(detail.defaultScenario?.value.name == "silver")
        #expect(detail.defaultScenario?.pickedBeforeAPlan?.name == "gold")
    }

    // The Scenarios screen lists the scenarios of one service

    /// The scenarios "Scenario with a text criterion", "Scenario with a rule set", and "Scenario without a
    /// criterion".
    @Test func theRowOfAScenarioStatesWhatTheScenarioHas() async throws {
        let text = try #require(NonBlankText(rawValue: "ABC123"))
        let service = try Sample.customers(defaultScenario: nil, scenarios: [
            Sample.scenario("gold customer", status: 201, criterion: .text(text), method: "POST", delay: 500),
            Sample.scenario("by rules", criterion: .rules(source: "{}")),
            Sample.scenario("error")
        ])

        let scenarios = try #require(try await rowsOf([service]).detail(of: customers)).scenarios

        #expect(scenarios.map(\.name) == ["gold customer", "by rules", "error"])
        #expect(scenarios.map(\.statusCode) == [201, 200, 200])
        #expect(scenarios.map(\.criterion) == [.text(text), .rules(source: "{}"), .none])
        #expect(scenarios.map(\.methodRestriction) == ["POST", nil, nil])
        #expect(scenarios.map(\.hasDelay) == [true, false, false])
        #expect(scenarios.first?.delayMillis == 500)
    }

    // The default scenario and the error scenario are marked

    /// The scenario "Designated default scenario".
    @Test func theDesignatedDefaultScenarioIsMarkedAndNoOtherScenario() async throws {
        let scenarios = try #require(try await rowsOf([Sample.customers(defaultScenario: "gold")]).detail(of: customers)).scenarios

        #expect(scenarios.map(\.name) == ["silver", "gold"])
        #expect(scenarios.map(\.isDefault) == [false, true])
    }

    /// The scenario "No designation".
    @Test func theFirstScenarioIsMarkedForAServiceThatDesignatesNoDefaultScenario() async throws {
        let scenarios = try #require(try await rowsOf([Sample.customers(defaultScenario: nil)]).detail(of: customers)).scenarios

        #expect(scenarios.map(\.isDefault) == [true, false])
    }

    /// The scenario "Error scenario".
    @Test func theDesignatedErrorScenarioIsMarked() async throws {
        let service = try Sample.customers(
            scenarios: [Sample.scenario("silver"), Sample.scenario("error")],
            errorScenarioID: Sample.scenarioID("error")
        )

        let scenarios = try #require(try await rowsOf([service]).detail(of: customers)).scenarios

        #expect(scenarios.map(\.isError) == [false, true])
    }

    /// The scenario "Error designation that names no scenario of the service".
    @Test func noScenarioIsMarkedForAnErrorDesignationThatNamesNoScenarioOfTheService() async throws {
        let ordersWithScenario = try Sample.orders(scenarios: [Sample.scenario("failed")])
        let service = try Sample.customers(errorScenarioID: Sample.scenarioID("failed"))

        let scenarios = try #require(try await rowsOf([service, ordersWithScenario]).detail(of: customers)).scenarios

        #expect(scenarios.map(\.isError) == [false, false])
    }

    // The picked default scenario is marked

    /// The scenario "Picked default scenario".
    @Test func thePickedDefaultScenarioIsMarkedAsTheDefaultScenarioAndAsPicked() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers()]))
        try await store.pickDefaultScenario(Sample.scenarioID("gold"), for: customers)

        let scenarios = try #require(await Rows(store.reading()).detail(of: customers)).scenarios

        #expect(scenarios.map(\.isDefault) == [false, true])
        #expect(scenarios.map(\.isPicked) == [false, true])
    }

    /// The scenario "A plan was applied over the pick".
    @Test func afterAPlanWasAppliedOverThePickTheDefaultScenarioAndThePickedOneAreTwoRows() async throws {
        let plan = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", scenarioName: "silver")])
        let store = try Sample.store(Sample.definitions([Sample.customers()], plans: [plan]))
        try await store.pickDefaultScenario(Sample.scenarioID("gold"), for: customers)
        try await store.applyPlan(plan.id)

        let scenarios = try #require(await Rows(store.reading()).detail(of: customers)).scenarios

        #expect(scenarios.map(\.isDefault) == [true, false])
        #expect(scenarios.map(\.isPicked) == [false, true])
    }

    /// The scenario "Nothing is picked".
    @Test func noScenarioIsMarkedAsPickedWhenNothingIsPicked() async throws {
        let scenarios = try #require(try await rowsOf([Sample.customers()]).detail(of: customers)).scenarios

        #expect(scenarios.map(\.isPicked) == [false, false])
    }

    // Definitions that share an identifier

    /// The scenario "Two services with one identifier".
    @Test func ofTwoServicesWithOneIdentifierBothAreListedAndTheFirstOpensItsSettings() async throws {
        let copy = Service(id: customers, name: "Customers copy", mockURL: "customers")
        let store = try Sample.store(Sample.definitions([Sample.customers(), copy]))
        try await store.pickDelay(milliseconds: 500, for: customers)

        let rows = await Rows(store.reading())

        #expect(rows.services.map(\.name) == ["Customers", "Customers copy"])
        #expect(Set(rows.services.map(\.id)).count == 2)
        #expect(rows.services.map(\.route) == [.serviceSettings(customers), nil])
        #expect(rows.services.map(\.hasPicks) == [true, false])
        #expect(rows.services.last?.spokenText.contains("an earlier service has this identifier") == true)
        #expect(rows.detail(of: customers)?.name == "Customers")
        #expect(rows.picks.map(\.serviceName) == ["Customers"])
    }

    /// The scenario "Two scenarios with one identifier".
    @Test func ofTwoScenariosWithOneIdentifierBothAreListedAndTheFirstCanBeChosen() async throws {
        let service = try Sample.customers(defaultScenario: "gold", scenarios: [
            Sample.scenario("silver"),
            Sample.scenario("gold"),
            Sample.scenario("gold copy", id: "scn-gold")
        ])
        let store = try Sample.store(Sample.definitions([service]))
        try await store.pickDefaultScenario(Sample.scenarioID("gold"), for: customers)

        let scenarios = try #require(await Rows(store.reading()).detail(of: customers)).scenarios

        #expect(scenarios.map(\.name) == ["silver", "gold", "gold copy"])
        #expect(Set(scenarios.map(\.id)).count == 3)
        #expect(scenarios.map(\.canBeChosen) == [true, true, false])
        #expect(scenarios.map(\.isDefault) == [false, true, false])
        #expect(scenarios.map(\.isPicked) == [false, true, false])
    }

    @Test func theIdentityOfARowStaysTheSameFromOneReadingToTheNext() async throws {
        let copy = Service(id: customers, name: "Customers copy", mockURL: "customers")
        let store = try Sample.store(Sample.definitions([Sample.customers(), copy, Sample.orders()]))
        let before = await Rows(store.reading())
        try await store.pickDelay(milliseconds: 500, for: orders)

        let after = await Rows(store.reading())

        #expect(after.services.map(\.id) == before.services.map(\.id))
        #expect(after.services != before.services)
    }
}
#endif
