@testable import DeviceMockeyLib
import Foundation
import Testing

/// The default plan of definitions, applied as it is when definitions are loaded. The cases follow those of
/// `PlanApplicationTest` of Mockey Redux for the default plan.
struct DefaultPlanTests {
    /// An item for a service that the definitions of the tests do not hold.
    private let shipping = PlanItem(serviceName: "Shipping", scenarioName: "ok")

    private let goldPath: Plan
    private let failedOrders: Plan

    init() throws {
        goldPath = try Mock.plan("Gold path", id: "plan-gold", items: [Planned.goldItem, shipping])
        failedOrders = try Mock.plan("Failed orders", id: "plan-failed", items: [
            PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static)
        ])
    }

    /// Returns the definitions of the tests with both plans, and with the settings that designate the plan
    /// with the given identifier as the default plan.
    private func definitions(defaultPlan: String?) throws -> Definitions {
        try Definitions(
            services: Planned.services().services,
            plans: [goldPath, failedOrders],
            settings: Settings(defaultPlanID: defaultPlan.map { try .named($0) })
        )
    }

    @Test func theDefaultPlanIsAppliedToDefinitionsThatWereLoaded() throws {
        let stored = try definitions(defaultPlan: "plan-gold")
        let loaded = try DefinitionsDocument.definitions(from: DefinitionsDocument.data(for: stored))

        let applied = loaded.applyingDefaultPlan()

        let customers = try Planned.customers(mode: .static, delay: 0, defaultScenario: "gold")
        #expect(try applied.definitions.services == [customers, Planned.orders(), Planned.billing()])
        #expect(applied.report == PlanApplyReport(plan: goldPath, skippedItems: [shipping], unresolvedScenarios: []))
        #expect(applied.definitions.plans == stored.plans)
        #expect(applied.definitions.settings == stored.settings)
    }

    @Test func thePlanThatIsDesignatedIsAppliedAndNoOther() throws {
        let applied = try definitions(defaultPlan: "plan-failed").applyingDefaultPlan()

        let orders = try Planned.orders(mode: .static, delay: 0, defaultScenario: "failed")
        #expect(try applied.definitions.services == [Planned.customers(), orders, Planned.billing()])
        #expect(applied.report == PlanApplyReport(plan: failedOrders, skippedItems: [], unresolvedScenarios: []))
    }

    @Test func withoutADefaultPlanNothingIsApplied() throws {
        let withoutDefault = try definitions(defaultPlan: nil)

        let applied = withoutDefault.applyingDefaultPlan()

        #expect(applied.report == nil)
        #expect(applied.definitions == withoutDefault)
    }

    @Test func aDesignationOfAPlanThatTheDefinitionsDoNotHoldAppliesNothing() throws {
        let dangling = try definitions(defaultPlan: "plan-gone")

        let applied = dangling.applyingDefaultPlan()

        #expect(applied.report == nil)
        #expect(applied.definitions == dangling)
        #expect(applied.definitions.settings.defaultPlanID?.rawValue == "plan-gone")
    }

    @Test func applyingTheDefaultPlanTwiceGivesTheSameDefinitionsAndTheSameReport() throws {
        let once = try definitions(defaultPlan: "plan-gold").applyingDefaultPlan()

        let twice = once.definitions.applyingDefaultPlan()

        #expect(twice.definitions == once.definitions)
        #expect(twice.report == once.report)
        #expect(once.report != nil)
    }

    @Test func theDefaultPlanOfTheFullFixturePutsTheServiceCustomersIntoStaticMode() throws {
        let stated = try Sample.full()
        let customers = try #require(stated.services.first)
        #expect(customers.responseMode == .dynamic)
        #expect(customers.delayMillis == 100)

        let applied = stated.applyingDefaultPlan()

        let gold = customers.defaultScenarioID
        let changed = try #require(applied.definitions.services.first)
        #expect(changed == customers.with(responseMode: .static, delayMillis: 250, defaultScenarioID: gold))
        #expect(applied.definitions.services.dropFirst() == stated.services.dropFirst())
        #expect(try applied.definitions == Sample.fullWithDefaultPlanApplied())
        #expect(try applied.report == PlanApplyReport(plan: Sample.plan(), skippedItems: [], unresolvedScenarios: []))
    }
}
