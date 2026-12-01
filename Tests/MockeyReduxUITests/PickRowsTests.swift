#if os(iOS)
import MockeyReduxLib
@testable import MockeyReduxUI
import Testing

/// The rows of the Reset picks screen, for the requirements "The Reset picks screen lists what is picked", "A
/// picked value that a plan changed", and "The Picks tab counts the services with picks" of the specification
/// `picks-screen`.
///
/// The picks of every test are made with a store, as the screens and an app make them.
struct PickRowsTests {
    private let customers: ServiceID
    private let orders: ServiceID

    init() throws {
        customers = try Sample.customersID()
        orders = try Sample.ordersID()
    }

    /// Returns a store that holds `Customers` before `Orders`, and the plans.
    private func customersAndOrders(plans: [Plan] = []) throws -> DefinitionStore {
        try Sample.store(Sample.definitions([Sample.customers(), Sample.orders()], plans: plans))
    }

    // The Reset picks screen lists what is picked

    /// The scenario "Picks for two services".
    @Test func theServicesWithPicksAreListedInTheOrderOfTheDefinitionsWithWhatIsPicked() async throws {
        let store = try customersAndOrders()
        try await store.pickDelay(milliseconds: 500, for: orders)
        try await store.pickDefaultScenario(Sample.scenarioID("gold"), for: customers)

        let rows = await Rows(store.reading()).picks

        #expect(rows.map(\.serviceName) == ["Customers", "Orders"])
        #expect(rows.map(\.id) == [customers, orders])
        #expect(rows.map { $0.settings.map(\.value) } == [
            [.defaultScenario(name: "gold")],
            [.delay(milliseconds: 500)]
        ])
        #expect(rows.map(\.route) == [.serviceSettings(customers), .serviceSettings(orders)])
    }

    /// The scenario "A plan was picked".
    @Test func theSettingsOfAPickedPlanAreListedForItsService() async throws {
        let item = PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .dynamic, delayMillis: 70)
        let plan = try Sample.errorPath(items: [item])
        let store = try customersAndOrders(plans: [plan])
        try await store.pickPlan(plan.id)

        let rows = await Rows(store.reading()).picks

        #expect(rows.map(\.serviceName) == ["Customers"])
        #expect(rows.first?.settings.map(\.value) == [
            .defaultScenario(name: "silver"),
            .responseMode(.dynamic),
            .delay(milliseconds: 70)
        ])
        #expect(rows.first?.settings.map(\.id) == [.defaultScenario, .responseMode, .delay])
        #expect(rows.first?.settings.map(\.planChangedSince) == [false, false, false])
    }

    /// The scenario "A plan was applied".
    @Test func aPlanThatWasAppliedListsNoService() async throws {
        let plan = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", responseMode: .static)])
        let store = try customersAndOrders(plans: [plan])
        try await store.applyPlan(plan.id)

        let rows = await Rows(store.reading()).picks

        #expect(rows.isEmpty)
    }

    // A picked value that a plan changed

    /// The scenario "A plan was applied over a picked delay".
    @Test func aPickedValueThatAPlanChangedIsListedAndSaidToBeChanged() async throws {
        let plan = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", delayMillis: 0)])
        let store = try customersAndOrders(plans: [plan])
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.applyPlan(plan.id)

        let row = try #require(await Rows(store.reading()).picks.first)

        #expect(row.serviceName == "Customers")
        #expect(row.settings == [PickedSettingRow(value: .delay(milliseconds: 500), planChangedSince: true)])
    }

    /// The scenario "No plan was applied since".
    @Test func aPickedValueThatNoPlanChangedSaysNothingAboutAPlan() async throws {
        let store = try customersAndOrders()
        try await store.pickDelay(milliseconds: 500, for: customers)

        let row = try #require(await Rows(store.reading()).picks.first)

        #expect(row.settings == [PickedSettingRow(value: .delay(milliseconds: 500), planChangedSince: false)])
    }

    @Test func aPickedModeAndAPickedScenarioThatAPlanChangedAreSaidToBeChanged() async throws {
        let item = PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .proxy, delayMillis: 250)
        let plan = try Sample.errorPath(items: [item])
        let store = try customersAndOrders(plans: [plan])
        try await store.pickDefaultScenario(Sample.scenarioID("gold"), for: customers)
        try await store.pickResponseMode(.dynamic, for: customers)
        try await store.pickDelay(milliseconds: 250, for: customers)
        try await store.applyPlan(plan.id)

        let row = try #require(await Rows(store.reading()).picks.first)

        #expect(row.settings == [
            PickedSettingRow(value: .defaultScenario(name: "gold"), planChangedSince: true),
            PickedSettingRow(value: .responseMode(.dynamic), planChangedSince: true),
            PickedSettingRow(value: .delay(milliseconds: 250), planChangedSince: false)
        ])
    }

    // The Picks tab counts the services with picks

    /// The scenario "Two services have picks".
    @Test func theServicesWithPicksAreCounted() async throws {
        let store = try customersAndOrders()
        try await store.pickDelay(milliseconds: 500, for: orders)
        try await store.pickResponseMode(.static, for: customers)
        try await store.pickDelay(milliseconds: 100, for: customers)

        #expect(await Rows(store.reading()).picks.count == 2)
    }

    /// The scenario "Nothing is picked".
    @Test func nothingIsCountedWhenNothingIsPicked() async throws {
        #expect(try await Rows(customersAndOrders().reading()).picks.isEmpty)
        #expect(Rows.empty.picks.isEmpty)
    }

    /// The scenario "A setting is picked on another tab".
    @MainActor
    @Test func aSettingThatAScreenPicksIsCountedWithoutAnotherReading() async throws {
        let model = try await Sample.model(for: customersAndOrders())

        #expect(model.rows.picks.isEmpty)

        await model.pickResponseMode(.static, for: customers)

        #expect(model.rows.picks.count == 1)
    }
}
#endif
