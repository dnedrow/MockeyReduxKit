@testable import DeviceMockeyLib
import Testing

/// How a plan, a service, and a scenario are found by name, and which plan is the default plan. The cases of
/// plans follow `PlanChangesTest` of Mockey Redux.
struct PlanLookupTests {
    private let goldPath: Plan
    private let silverPath: Plan
    private let withPlans: Definitions

    init() throws {
        goldPath = try Mock.plan("Gold path", id: "plan-gold")
        silverPath = try Mock.plan("Silver path", id: "plan-silver")
        withPlans = Definitions(plans: [goldPath, silverPath])
    }

    @Test func aPlanIsFoundByItsIdentifier() throws {
        #expect(try withPlans.plan(.named("plan-silver")) == silverPath)
        #expect(try withPlans.plan(.named("plan-gone")) == nil)
        #expect(try withPlans.plan(.named("PLAN-GOLD")) == nil)
        #expect(try Definitions.empty.plan(.named("plan-gold")) == nil)
    }

    @Test func aPlanIsFoundByItsNameWithoutRegardToLetterCaseAndSurroundingWhitespace() {
        #expect(withPlans.plan(named: "gold PATH") == goldPath)
        #expect(withPlans.plan(named: "  Silver path\n") == silverPath)
        #expect(withPlans.plan(named: "\t GOLD PATH \t") == goldPath)
        #expect(withPlans.plan(named: "Gold") == nil)
        #expect(withPlans.plan(named: "Goldpath") == nil)
        #expect(withPlans.plan(named: "") == nil)
    }

    @Test func theWhitespaceAroundTheNameOfAPlanIsDisregardedToo() throws {
        let padded = try Mock.plan(" \tGold path ", id: "plan-padded")

        #expect(Definitions(plans: [silverPath, padded]).plan(named: "gold path") == padded)
    }

    @Test func ofSeveralPlansWithOneNameTheFirstIsFound() throws {
        let second = try Mock.plan("GOLD PATH", id: "plan-second")

        #expect(Definitions(plans: [silverPath, goldPath, second]).plan(named: "gold path") == goldPath)
        #expect(Definitions(plans: [silverPath, second, goldPath]).plan(named: "gold path") == second)
    }

    @Test func theDefaultPlanIsThePlanThatTheSettingsDesignate() {
        let definitions = Definitions(plans: [goldPath, silverPath], settings: Settings(defaultPlanID: silverPath.id))

        #expect(definitions.defaultPlan == silverPath)
    }

    @Test func settingsThatDesignateNoPlanGiveNoDefaultPlan() {
        #expect(withPlans.defaultPlan == nil)
        #expect(Definitions.empty.defaultPlan == nil)
    }

    @Test func aDesignationOfAPlanThatTheDefinitionsDoNotHoldIsNoDefaultPlan() throws {
        let dangling = try Definitions(plans: [goldPath], settings: Settings(defaultPlanID: .named("plan-gone")))

        #expect(dangling.settings.defaultPlanID?.rawValue == "plan-gone")
        #expect(dangling.defaultPlan == nil)
    }

    @Test func aServiceIsFoundByItsNameWithoutRegardToLetterCaseAndSurroundingWhitespace() throws {
        let customers = try Mock.service("Customers")
        let orders = try Mock.service(" Orders\t")
        let definitions = Definitions(services: [customers, orders])

        #expect(definitions.service(named: "customers") == customers)
        #expect(definitions.service(named: "\t CUSTOMERS  ") == customers)
        #expect(definitions.service(named: "orders") == orders)
        #expect(definitions.service(named: "Customer") == nil)
        #expect(definitions.service(named: "") == nil)
    }

    @Test func ofSeveralServicesWithOneNameTheFirstIsFound() throws {
        let customers = try Mock.service("Customers")
        let twin = try Mock.service("customers")

        #expect(Definitions(services: [customers, twin]).service(named: "CUSTOMERS") == customers)
        #expect(Definitions(services: [twin, customers]).service(named: "CUSTOMERS") == twin)
    }

    @Test func aScenarioIsFoundByItsNameAmongTheScenariosOfItsService() throws {
        let silver = try Mock.scenario("silver")
        let gold = try Mock.scenario(" Gold\t")
        let customers = try Mock.service("Customers", scenarios: [silver, gold])
        let orders = try Mock.service("Orders", scenarios: [Mock.scenario("ok")])

        #expect(customers.scenario(named: "SILVER") == silver)
        #expect(customers.scenario(named: "\tgold ") == gold)
        #expect(customers.scenario(named: "ok") == nil)
        #expect(customers.scenario(named: "") == nil)
        #expect(orders.scenario(named: "gold") == nil)
    }

    @Test func ofSeveralScenariosWithOneNameTheFirstIsFound() throws {
        let first = try Mock.scenario("Gold", id: "scn-first")
        let second = try Mock.scenario("gold", id: "scn-second")
        let silver = try Mock.scenario("silver")

        #expect(try Mock.service("Twins", scenarios: [silver, first, second]).scenario(named: "gold") == first)
        #expect(try Mock.service("Twins", scenarios: [silver, second, first]).scenario(named: "gold") == second)
    }
}
