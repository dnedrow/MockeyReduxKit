#if os(iOS)
import MockeyReduxLib
@testable import MockeyReduxUI
import Testing

/// The rows of the Plans screen, for the requirements "The Plans screen lists the plans", "The items of a
/// plan", and "Plans that share an identifier" of the specification `plans-screen`.
struct PlanRowsTests {
    /// Returns the rows of the plans of a store that holds `Customers`, `Orders`, and the plans.
    private func planRows(_ plans: [Plan], defaultPlan: String? = nil) async throws -> [PlanRow] {
        let definitions = try Sample.definitions([Sample.customers(), Sample.orders()], plans: plans, defaultPlan: defaultPlan)
        return try await Rows(Sample.store(definitions).reading()).plans
    }

    // The Plans screen lists the plans

    /// The scenario "Plans in the order of the definitions".
    @Test func thePlansAreListedInTheOrderOfTheDefinitions() async throws {
        let rows = try await planRows([Sample.goldPath(), Sample.errorPath(items: [])])

        #expect(rows.map(\.name) == ["Gold path", "Error path"])
    }

    /// The scenario "Plan with a description and tags".
    @Test func theRowOfAPlanShowsItsDescriptionItsTagsAndTheNumberOfItsItems() async throws {
        let row = try #require(try await planRows([Sample.goldPath()]).first)

        #expect(row.description == "Everything gold")
        #expect(row.tags == Tags(["demo"]))
        #expect(row.items.count == 2)
        #expect(Texts.items(row.items.count) == "2 items")
    }

    @Test func theRowOfAPlanWithoutADescriptionAndTagsHasNone() async throws {
        let row = try #require(try await planRows([Sample.errorPath(items: [])]).first)

        #expect(row.description == nil)
        #expect(row.tags.isEmpty)
    }

    /// The scenario "Default plan".
    @Test func theDefaultPlanIsMarkedAndNoOtherPlan() async throws {
        let rows = try await planRows([Sample.goldPath(), Sample.errorPath(items: [])], defaultPlan: "plan-gold")

        #expect(rows.map(\.isDefault) == [true, false])
    }

    /// The scenario "Designation that names no plan".
    @Test func noPlanIsMarkedForADesignationThatNamesNoPlan() async throws {
        let rows = try await planRows([Sample.goldPath(), Sample.errorPath(items: [])], defaultPlan: "plan-gone")

        #expect(rows.map(\.isDefault) == [false, false])
    }

    @Test func noPlanIsMarkedWhenTheSettingsDesignateNone() async throws {
        let rows = try await planRows([Sample.goldPath()])

        #expect(rows.map(\.isDefault) == [false])
    }

    // The items of a plan

    /// The scenario "Item with a scenario name".
    @Test func anItemShowsItsServiceItsScenarioItsModeAndItsDelay() async throws {
        let item = PlanItem(serviceName: "Customers", scenarioName: "gold customer", responseMode: .static, delayMillis: 250)

        let row = try #require(try await planRows([Sample.errorPath(items: [item])]).first?.items.first)

        #expect(row.serviceName == "Customers")
        #expect(row.scenarioName == "gold customer")
        #expect(row.responseMode == .static)
        #expect(row.delayMillis == 250)
        #expect(row.spokenText == "Customers, static mode, default scenario gold customer, delay 250 ms")
    }

    /// The scenario "Item without a scenario name".
    @Test func anItemWithoutAScenarioNameStatesNone() async throws {
        let item = PlanItem(serviceName: "Orders", responseMode: .proxy, delayMillis: 0)

        let row = try #require(try await planRows([Sample.errorPath(items: [item])]).first?.items.first)

        #expect(row.serviceName == "Orders")
        #expect(row.scenarioName == nil)
        #expect(row.responseMode == .proxy)
        #expect(row.delayMillis == 0)
        #expect(row.spokenText == "Orders, proxy mode, delay 0 ms. The default scenario stays as it is.")
    }

    /// The scenario "Plan without items".
    @Test func aPlanWithoutItemsHasNoItemRows() async throws {
        let row = try #require(try await planRows([Sample.errorPath(items: [])]).first)

        #expect(row.items.isEmpty)
        #expect(Texts.items(row.items.count) == "No items")
    }

    @Test func theItemsAreInTheOrderOfThePlanAndItemsForOneServiceHaveIdentitiesOfTheirOwn() async throws {
        let items = [
            PlanItem(serviceName: "Customers", responseMode: .static),
            PlanItem(serviceName: "Orders"),
            PlanItem(serviceName: "Customers", responseMode: .dynamic)
        ]

        let rows = try #require(try await planRows([Sample.errorPath(items: items)]).first).items

        #expect(rows.map(\.serviceName) == ["Customers", "Orders", "Customers"])
        #expect(rows.map(\.responseMode) == [.static, .proxy, .dynamic])
        #expect(Set(rows.map(\.id)).count == 3)
    }

    // Plans that share an identifier

    /// The scenario "Two plans with one identifier".
    @Test func ofTwoPlansWithOneIdentifierBothAreListedAndTheFirstCanBeUsed() async throws {
        let copy = try Sample.plan("Gold path copy", id: "plan-gold")

        let rows = try await planRows([Sample.goldPath(), copy], defaultPlan: "plan-gold")

        #expect(rows.map(\.name) == ["Gold path", "Gold path copy"])
        #expect(Set(rows.map(\.id)).count == 2)
        #expect(rows.map(\.canBeUsed) == [true, false])
        #expect(rows.map(\.isDefault) == [true, false])
    }
}
#endif
