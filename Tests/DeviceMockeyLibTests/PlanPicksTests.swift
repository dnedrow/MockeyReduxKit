@testable import DeviceMockeyLib
import Testing

/// The settings that applying a plan gives to services, which are what the pick of that plan remembers: the
/// requirement "What the pick of a plan remembers" of the specification `service-picks`, for the function
/// that applies a plan.
struct PlanPicksTests {
    private let customers: ServiceID
    private let orders: ServiceID

    init() throws {
        customers = try .named("svc-Customers")
        orders = try .named("svc-Orders")
    }

    /// Returns what applying a plan with the given items to the three services of the tests of plans gives.
    private func applied(_ items: [PlanItem]) throws -> AppliedPlan {
        try Planned.services().applied(Mock.plan("Picked", items: items))
    }

    @Test func anItemGivesItsResponseModeAndItsDelay() throws {
        let item = PlanItem(serviceName: "Customers", responseMode: .dynamic, delayMillis: 100)

        let given = try applied([item]).given

        let settings = PickedSettings(responseMode: .dynamic, delayMillis: 100)
        #expect(given == [ServicePick(service: customers, settings: settings)])
    }

    @Test func anItemThatNamesAScenarioOfItsServiceGivesThatDefaultScenarioAsWell() throws {
        let given = try applied([Planned.goldItem]).given

        let settings = try PickedSettings(defaultScenarioID: .named("scn-gold"), responseMode: .static, delayMillis: 0)
        #expect(given == [ServicePick(service: customers, settings: settings)])
    }

    @Test func anItemThatNamesNoScenarioOfItsServiceGivesNoDefaultScenario() throws {
        let unknown = PlanItem(serviceName: "Customers", scenarioName: "platinum", responseMode: .dynamic, delayMillis: 70)
        let foreign = PlanItem(serviceName: "Customers", scenarioName: "ok", responseMode: .static, delayMillis: 30)

        let applied = try applied([unknown, foreign])

        #expect(applied.given.map(\.settings) == [
            PickedSettings(responseMode: .dynamic, delayMillis: 70),
            PickedSettings(responseMode: .static, delayMillis: 30)
        ])
        #expect(applied.report.unresolvedScenarios.map(\.scenarioName) == ["platinum", "ok"])
    }

    @Test func aSkippedItemGivesNothing() throws {
        let applied = try applied([PlanItem(serviceName: "Shipping", scenarioName: "ok", responseMode: .static)])

        #expect(applied.given.isEmpty)
        #expect(applied.report.skippedItems.map(\.serviceName) == ["Shipping"])
    }

    @Test func theSettingsAreInTheOrderOfTheItemsAndASkippedItemLeavesNoGap() throws {
        let applied = try applied([
            PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static),
            PlanItem(serviceName: "Shipping"),
            PlanItem(serviceName: "Customers", responseMode: .dynamic, delayMillis: 100)
        ])

        #expect(applied.given.map(\.service) == [orders, customers])
    }

    @Test func aServiceIsNamedByItsIdentifierWhateverTheItemCallsIt() throws {
        let given = try applied([PlanItem(serviceName: " CUSTOMERS ", responseMode: .static)]).given

        #expect(given.map(\.service) == [customers])
    }

    @Test func ofSeveralServicesWithOneNameTheIdentifierOfTheFirstIsGiven() throws {
        let first = try Service(id: .named("svc-first"), name: "Customers", mockURL: "customer/{id}")
        let second = try Service(id: .named("svc-second"), name: "Customers", mockURL: "client/{id}")
        let plan = try Mock.plan("Picked", items: [PlanItem(serviceName: "Customers", responseMode: .static)])

        let given = Definitions(services: [first, second]).applied(plan).given

        #expect(given.map(\.service.rawValue) == ["svc-first"])
    }

    @Test func theLastOfSeveralItemsForOneServiceCounts() throws {
        var picks = Picks()

        picks.add(try applied([
            PlanItem(serviceName: "Customers", scenarioName: "gold", responseMode: .static, delayMillis: 100),
            PlanItem(serviceName: "Customers", responseMode: .dynamic, delayMillis: 300)
        ]).given)

        let last = try PickedSettings(defaultScenarioID: .named("scn-gold"), responseMode: .dynamic, delayMillis: 300)
        #expect(picks.settings == [customers: last])
    }

    @Test func thePlanFunctionGivesTheSameDefinitionsAndTheSameReportWithAndWithoutTheSettings() throws {
        let stated = try Planned.services()

        for plan in try [Planned.goldPath(), Planned.errorPath(), Mock.plan("Empty")] {
            let applied = stated.applied(plan)
            let applying = stated.applying(plan)

            #expect(applied.definitions == applying.definitions)
            #expect(applied.report == applying.report)
        }
    }

    @Test func thePicksOfAPlanGiveTheDefinitionsThatThePlanGives() throws {
        let stated = try Planned.services()

        for plan in try [Planned.goldPath(), Planned.errorPath()] {
            let applied = stated.applied(plan)
            var picks = Picks()
            picks.add(applied.given)

            #expect(stated.applying(picks) == applied.definitions)
        }
    }

    @Test func aPlanWithoutItemsGivesNothing() throws {
        #expect(try applied([]).given.isEmpty)
    }
}
