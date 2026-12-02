@testable import DeviceMockeyLib
import Testing

/// The scenarios of "Applying a plan", "Items without a scenario name", "Order of items and names that occur
/// more than once", "Items that cannot be applied", "Report of an applied plan", and "A plan changes only the
/// settings of services" of the specification `service-plans`. The cases are those of `PlanApplicationTest`
/// of Mockey Redux that need no saving and no deleting of plans.
struct PlanApplicationTests {
    /// The item that puts `Customers` into static mode with the default scenario `gold` and no delay.
    private let goldItem = Planned.goldItem

    /// Returns the service `Customers` as the item `goldItem` puts it.
    private func goldCustomers(mode: ResponseMode = .static, delay: Int = 0) throws -> Service {
        try Planned.customers(mode: mode, delay: delay, defaultScenario: "gold")
    }

    /// Returns a scenario name that names no scenario of its service, which is `Customers` unless another
    /// one is given.
    private func unresolved(_ scenarioName: String, of serviceName: String = "Customers") -> UnresolvedScenario {
        UnresolvedScenario(serviceName: serviceName, scenarioName: scenarioName)
    }

    /// Returns what applying a plan with the items gives, for the definitions of the tests or for others.
    private func applied(
        _ items: PlanItem...,
        to definitions: Definitions? = nil
    ) throws -> (definitions: Definitions, report: PlanApplyReport) {
        try (definitions ?? Planned.services()).applying(Mock.plan("Gold path", id: "plan-gold", items: items))
    }

    @Test func theServicesOfAPlanArePutIntoTheStateOfThePlan() throws {
        let failing = PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static, delayMillis: 900)

        let applied = try applied(goldItem, failing)

        let failedOrders = try Planned.orders(mode: .static, delay: 900, defaultScenario: "failed")
        #expect(try applied.definitions.service("Customers") == goldCustomers())
        #expect(try applied.definitions.service("Orders") == failedOrders)
        #expect(applied.report.skippedItems.isEmpty)
        #expect(applied.report.unresolvedScenarios.isEmpty)
    }

    @Test func theServicesOutsideAPlanStayAsTheyAre() throws {
        let applied = try applied(goldItem)

        #expect(try Array(applied.definitions.services.dropFirst()) == [Planned.orders(), Planned.billing()])
        #expect(try applied.definitions.services.map(\.id) == Planned.services().services.map(\.id))
    }

    @Test func namesAreComparedWithoutRegardToLetterCaseAndSurroundingWhitespace() throws {
        let item = PlanItem(
            serviceName: "  CUSTOMERS\t", scenarioName: " Gold ", responseMode: .dynamic, delayMillis: 10
        )

        let applied = try applied(item)

        #expect(try applied.definitions.service("Customers") == goldCustomers(mode: .dynamic, delay: 10))
        #expect(applied.report.skippedItems.isEmpty)
        #expect(applied.report.unresolvedScenarios.isEmpty)
    }

    @Test func anItemWithoutAScenarioNameLeavesTheDefaultScenarioAndReportsNothing() throws {
        let applied = try applied(
            PlanItem(serviceName: "Customers", responseMode: .dynamic, delayMillis: 100),
            PlanItem(serviceName: "Billing", responseMode: .dynamic, delayMillis: 3)
        )

        #expect(try applied.definitions.service("Customers") == Planned.customers(mode: .dynamic, delay: 100))
        #expect(try applied.definitions.service("Billing") == Planned.billing(mode: .dynamic, delay: 3))
        #expect(applied.report.skippedItems.isEmpty)
        #expect(applied.report.unresolvedScenarios.isEmpty)
    }

    @Test func ofSeveralItemsForOneServiceTheLastOneCounts() throws {
        let applied = try applied(
            PlanItem(serviceName: "Customers", responseMode: .static, delayMillis: 100),
            PlanItem(serviceName: "customers", responseMode: .dynamic, delayMillis: 300)
        )

        #expect(try applied.definitions.service("Customers") == Planned.customers(mode: .dynamic, delay: 300))
    }

    @Test func aLaterItemThatNamesNoScenarioOfTheServiceKeepsTheDefaultScenarioOfAnEarlierOne() throws {
        let applied = try applied(
            goldItem,
            PlanItem(serviceName: "customers", scenarioName: "platinum", responseMode: .dynamic)
        )

        #expect(try applied.definitions.service("Customers") == goldCustomers(mode: .dynamic))
        #expect(applied.report.unresolvedScenarios == [unresolved("platinum")])
    }

    @Test func everyItemForOneServiceIsAppliedToTheResultOfTheItemsBeforeIt() throws {
        let applied = try applied(
            goldItem,
            PlanItem(serviceName: "customers", scenarioName: "silver", responseMode: .dynamic, delayMillis: 30),
            PlanItem(serviceName: "Customers", scenarioName: "none")
        )

        #expect(try applied.definitions.service("Customers") == Planned.customers(mode: .proxy, delay: 0))
        #expect(applied.report.unresolvedScenarios == [unresolved("none")])
    }

    @Test func ofSeveralServicesWithOneNameTheFirstIsPutIntoTheStateOfThePlan() throws {
        let twin = try Mock.service("customers", mockURL: "clients", mode: .proxy, scenarios: [Planned.gold()])
        let definitions = try Definitions(services: [Planned.customers(), twin])

        let applied = try applied(goldItem, to: definitions)

        #expect(try applied.definitions.services == [goldCustomers(), twin])
    }

    @Test func ofSeveralScenariosWithOneNameTheFirstBecomesTheDefaultScenario() throws {
        let first = try Mock.scenario("Gold", id: "scn-first")
        let second = try Mock.scenario("gold", id: "scn-second")
        let twins = try Mock.service("Twins", mockURL: "twins", scenarios: [Planned.silver(), first, second])

        let item = PlanItem(serviceName: "Twins", scenarioName: "gold")

        let applied = try applied(item, to: Definitions(services: [twins]))

        #expect(try applied.definitions.service("Twins").defaultScenarioID == first.id)
    }

    @Test func anItemWhoseServiceDoesNotExistIsSkippedAndTheOthersApply() throws {
        let deleted = PlanItem(serviceName: "Shipping", scenarioName: "ok", responseMode: .static, delayMillis: 5)
        let gone = PlanItem(serviceName: "Customer", scenarioName: "gold")

        let applied = try applied(deleted, goldItem, gone)

        #expect(applied.report.skippedItems == [deleted, gone])
        #expect(applied.report.unresolvedScenarios.isEmpty)
        #expect(try applied.definitions.service("Customers") == goldCustomers())
        #expect(applied.definitions.services.map(\.name) == ["Customers", "Orders", "Billing"])
    }

    @Test func anItemWhoseScenarioDoesNotExistSetsTheModeAndTheDelayAndLeavesTheDefaultScenario() throws {
        let item = PlanItem(
            serviceName: "customers", scenarioName: "platinum", responseMode: .dynamic, delayMillis: 70
        )

        let applied = try applied(item)

        #expect(try applied.definitions.service("Customers") == Planned.customers(mode: .dynamic, delay: 70))
        #expect(applied.report.unresolvedScenarios == [unresolved("platinum")])
        #expect(applied.report.skippedItems.isEmpty)
    }

    @Test func aScenarioOfAnotherServiceIsNoScenarioOfTheItem() throws {
        let applied = try applied(
            PlanItem(serviceName: "Customers", scenarioName: "ok", responseMode: .static),
            PlanItem(serviceName: "Billing", scenarioName: "gold")
        )

        #expect(try applied.definitions.service("Customers").defaultScenarioID == Planned.silver().id)
        #expect(try applied.definitions.service("Billing").defaultScenarioID == nil)
        #expect(applied.report.unresolvedScenarios == [unresolved("ok"), unresolved("gold", of: "Billing")])
    }

    @Test func theReportOfAPlanThatWasAppliedCompletelyStatesThePlanAndNothingElse() throws {
        let plan = try Mock.plan("Gold path", id: "plan-gold", items: [
            goldItem, PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static)
        ])

        let report = try Planned.services().applying(plan).report

        #expect(report == PlanApplyReport(plan: plan, skippedItems: [], unresolvedScenarios: []))
    }

    @Test func theReportNamesTheItemsThatWereSkippedAndTheScenarioNamesThatNamedNoScenario() throws {
        let shipping = PlanItem(serviceName: "Shipping", scenarioName: "ok")
        let platinum = PlanItem(serviceName: "customers", scenarioName: "platinum", responseMode: .static)
        let plan = try Mock.plan("Gold path", id: "plan-gold", items: [shipping, platinum, goldItem])

        let report = try Planned.services().applying(plan).report

        #expect(report.plan == plan)
        #expect(report.skippedItems == [shipping])
        #expect(report.unresolvedScenarios == [unresolved("platinum")])
        #expect(report.unresolvedScenarios.map(\.serviceName) == ["Customers"])
    }

    @Test func applyingAPlanChangesNoPlanNoTwistConfigurationAndNoSetting() throws {
        let goldPath = try Mock.plan("Gold path", id: "plan-gold", items: [goldItem])
        let errorPath = try Mock.plan("Error path", id: "plan-error", items: [
            PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static)
        ])
        let twist = try Mock.twist(["qa1": "qa2"])
        let settings = Settings(enabledTwistID: twist.id, defaultPlanID: goldPath.id)
        let definitions = try Definitions(
            services: Planned.services().services, plans: [goldPath, errorPath], twists: [twist], settings: settings
        )

        let applied = definitions.applying(errorPath)

        #expect(applied.report.plan == errorPath)
        #expect(applied.definitions.plans == [goldPath, errorPath])
        #expect(applied.definitions.twists == [twist])
        #expect(applied.definitions.settings == settings)
        #expect(applied.definitions.defaultPlan == goldPath)
        #expect(applied.definitions != definitions)
    }

    @Test func aPlanChangesNothingOfAServiceButItsResponseModeItsDelayAndItsDefaultScenario() throws {
        let before = try Sample.customers()
        let item = PlanItem(serviceName: "Customers", scenarioName: "error", responseMode: .static, delayMillis: 5)

        let after = try applied(item, to: Definitions(services: [before])).definitions.service("Customers")

        #expect(after.responseMode == .static)
        #expect(after.delayMillis == 5)
        #expect(after.defaultScenarioID?.rawValue == "scn-error")
        #expect(after.id == before.id)
        #expect(after.realURLs == before.realURLs)
        #expect(after.tags == before.tags)
        #expect(after.errorScenarioID == before.errorScenarioID)
        #expect(after.scenarios == before.scenarios)
        let restored = after.with(
            responseMode: before.responseMode,
            delayMillis: before.delayMillis,
            defaultScenarioID: before.defaultScenarioID
        )
        #expect(restored == before)
    }

    @Test func aPlanWithoutItemsChangesNothing() throws {
        let applied = try applied()

        #expect(try applied.definitions == Planned.services())
        #expect(applied.report.skippedItems.isEmpty)
        #expect(applied.report.unresolvedScenarios.isEmpty)
    }

    @Test func applyingAPlanASecondTimeChangesNothingMoreAndGivesTheSameReport() throws {
        let plan = try Mock.plan("Gold path", id: "plan-gold", items: [
            goldItem,
            PlanItem(serviceName: "Shipping"),
            PlanItem(serviceName: "Orders", scenarioName: "none", responseMode: .static, delayMillis: 1)
        ])
        let once = try Planned.services().applying(plan)

        let twice = once.definitions.applying(plan)

        #expect(twice.definitions == once.definitions)
        #expect(twice.report == once.report)
    }
}

extension Definitions {
    /// Returns the only service with exactly the given name, which a test knows to be there.
    fileprivate func service(_ name: String) throws -> Service {
        let named = services.filter { $0.name == name }
        #expect(named.count == 1)
        return try #require(named.first)
    }
}
