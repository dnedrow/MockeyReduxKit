import DeviceMockeyLib
import Foundation
import Testing

/// The plans that a caller applies to the current definitions of a store: which plan is applied, how long
/// what it changed lasts, and that nothing of it is saved.
struct DefinitionStorePlanTests {
    private let goldPath: Plan
    private let errorPath: Plan

    /// The services `Customers`, `Orders`, and `Billing` with both plans, and without a default plan.
    private let stated: Definitions

    init() throws {
        goldPath = try Planned.goldPath()
        errorPath = try Planned.errorPath()
        stated = try Planned.definitions(plans: [goldPath, errorPath])
    }

    /// Returns a store that starts with the given definitions.
    private func store(holding definitions: Definitions) throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(definitions))
    }

    // Which plan is applied

    @Test func aPlanIsAppliedByItsIdentifier() async throws {
        let store = try store(holding: stated)

        let report = try await store.applyPlan(.named("plan-gold"))

        #expect(try await store.definitions.services == Planned.goldServices())
        #expect(report.plan == goldPath)
        #expect(report.skippedItems.isEmpty)
        #expect(report.unresolvedScenarios.isEmpty)
    }

    @Test func aPlanIsAppliedByItsNameWithoutRegardToLetterCaseAndSurroundingWhitespace() async throws {
        let store = try store(holding: stated)

        let report = try await store.applyPlan(named: " gold PATH ")

        #expect(try await store.definitions.services == Planned.goldServices())
        #expect(report.plan == goldPath)
    }

    @Test func ofSeveralPlansWithOneNameTheFirstIsApplied() async throws {
        let failedOrders = PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static)
        let first = try Mock.plan("Gold path", id: "plan-first", items: [failedOrders])
        let store = try store(holding: Planned.definitions(plans: [errorPath, first, goldPath]))

        let report = try await store.applyPlan(named: "Gold path")

        let orders = try Planned.orders(mode: .static, delay: 0, defaultScenario: "failed")
        #expect(report.plan == first)
        #expect(try await store.definitions.services == [Planned.customers(), orders, Planned.billing()])
    }

    @Test func anIdentifierThatNoPlanHasFailsAndLeavesTheDefinitionsAsTheyWere() async throws {
        let store = try store(holding: stated)

        let failure = await #expect(throws: PlanNotFound.self) {
            try await store.applyPlan(.named("plan-gone"))
        }

        #expect(try failure == .identifier(.named("plan-gone")))
        #expect(failure?.description == "No plan has the identifier plan-gone.")
        #expect(await store.definitions == stated)
    }

    @Test func aNameThatNoPlanHasFailsAndLeavesTheDefinitionsAsTheyWere() async throws {
        let store = try store(holding: stated)

        let failure = await #expect(throws: PlanNotFound.self) {
            try await store.applyPlan(named: "Silver path")
        }

        #expect(failure == .name("Silver path"))
        #expect(failure?.description == "No plan has the name 'Silver path'.")
        #expect(await store.definitions == stated)
    }

    @Test func aPartOfANameIsNoNameOfAPlan() async throws {
        let store = try store(holding: stated)

        for name in ["Gold", "Goldpath", "plan-gold", "", "  "] {
            let failure = await #expect(throws: PlanNotFound.self) {
                try await store.applyPlan(named: name)
            }
            #expect(failure == .name(name))
        }
        #expect(await store.definitions == stated)
    }

    @Test func aPlanOfDefinitionsThatWereReplacedIsNotFound() async throws {
        let store = try DefinitionStore()
        try await store.importDocument(DefinitionsDocument.data(for: stated))
        #expect(await store.definitions.plans.map(\.name) == ["Gold path", "Error path"])
        let replacement = try await store.importDocument(.customersOnly)

        let failure = await #expect(throws: PlanNotFound.self) {
            try await store.applyPlan(.named("plan-gold"))
        }

        #expect(try failure == .identifier(.named("plan-gold")))
        #expect(await store.definitions == replacement)
        #expect(await store.definitions.plans.isEmpty)
    }

    // What a plan reports

    @Test func theReportOfAPlanNamesTheItemsThatWereSkippedAndTheScenarioNamesThatNamedNoScenario() async throws {
        let shipping = PlanItem(serviceName: "Shipping", scenarioName: "ok")
        let platinum = PlanItem(serviceName: "customers", scenarioName: "platinum", responseMode: .dynamic)
        let plan = try Mock.plan("Mixed", items: [shipping, platinum])
        let store = try store(holding: Planned.definitions(plans: [plan]))

        let report = try await store.applyPlan(named: "Mixed")

        #expect(report.plan == plan)
        #expect(report.skippedItems == [shipping])
        #expect(report.unresolvedScenarios.map(\.serviceName) == ["Customers"])
        #expect(report.unresolvedScenarios.map(\.scenarioName) == ["platinum"])
        let customers = try Planned.customers(mode: .dynamic, delay: 0)
        #expect(try await store.definitions.services == [customers, Planned.orders(), Planned.billing()])
    }

    @Test func theDefaultPlanAppliedAgainGivesTheReportThatTheLoadGaveToNobody() async throws {
        let shipping = PlanItem(serviceName: "Shipping", scenarioName: "ok")
        let plan = try Mock.plan("Gold path", id: "plan-gold", items: [Planned.goldItem, shipping])
        let store = try store(holding: Planned.definitions(plans: [plan], defaultPlan: "plan-gold"))
        let started = await store.definitions

        let report = try await store.applyPlan(#require(started.settings.defaultPlanID))

        #expect(report.plan == plan)
        #expect(report.skippedItems == [shipping])
        #expect(await store.definitions == started)
    }

    // How long an applied plan lasts

    @Test func aLaterPlanLeavesTheServicesThatItDoesNotNameAsAnEarlierPlanPutThem() async throws {
        let customersOnly = try Mock.plan("Customers only", items: [Planned.goldItem])
        let ordersOnly = try Mock.plan("Orders only", items: [
            PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static)
        ])
        let store = try store(holding: Planned.definitions(plans: [customersOnly, ordersOnly]))
        try await store.applyPlan(named: "Customers only")
        let customers = try Planned.customers(mode: .static, delay: 0, defaultScenario: "gold")
        #expect(await store.definitions.services.first == customers)

        try await store.applyPlan(named: "Orders only")

        let orders = try Planned.orders(mode: .static, delay: 0, defaultScenario: "failed")
        #expect(try await store.definitions.services == [customers, orders, Planned.billing()])
    }

    @Test func aLaterPlanDoesNotBringBackTheSettingsOfTheDefaultPlan() async throws {
        let ordersOnly = try Mock.plan("Orders only", items: [
            PlanItem(serviceName: "Orders", scenarioName: "ok", responseMode: .dynamic, delayMillis: 40)
        ])
        let plans = [goldPath, errorPath, ordersOnly]
        let store = try store(holding: Planned.definitions(plans: plans, defaultPlan: "plan-gold"))
        try await store.applyPlan(named: "Error path")

        try await store.applyPlan(named: "Orders only")

        let customers = try Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold")
        #expect(try await store.definitions.services == [customers, Planned.orders(), Planned.billing()])
    }

    @Test func theDefaultPlanAppliedAgainPutsTheServicesBackIntoItsState() async throws {
        let store = try store(holding: Planned.definitions(plans: [goldPath, errorPath], defaultPlan: "plan-gold"))
        let started = await store.definitions
        #expect(try started.services == Planned.goldServices())
        try await store.applyPlan(named: "Error path")
        let customers = try Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold")
        let orders = try Planned.orders(mode: .static, delay: 0, defaultScenario: "failed")
        #expect(try await store.definitions.services == [customers, orders, Planned.billing()])

        try await store.applyPlan(.named("plan-gold"))

        #expect(try await store.definitions.services == Planned.goldServices())
        #expect(await store.definitions == started)
    }

    @Test func anImportAfterAPlanLeavesNothingOfWhatThePlanChanged() async throws {
        let services = try [Planned.customers(mode: .static), Planned.orders(), Planned.billing()]
        let document = try DefinitionsDocument.data(for: Definitions(services: services, plans: [errorPath]))
        let store = try DefinitionStore()
        try await store.importDocument(document)
        try await store.applyPlan(named: "Error path")
        #expect(await store.definitions.services.first?.responseMode == .proxy)

        let imported = try await store.importDocument(document)

        #expect(imported.settings.defaultPlanID == nil)
        #expect(await store.definitions.services.first?.responseMode == .static)
        #expect(await store.definitions.services == services)
    }

    // Nothing of a plan is saved

    @Test func applyingAPlanGivesTheStorageNothing() async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(DefinitionsDocument.data(for: stated))
        #expect(storage.saves == [stated])

        try await store.applyPlan(named: "Gold path")

        #expect(await store.definitions.services != stated.services)
        #expect(storage.saves == [stated])
        #expect(storage.held == stated)
    }

    @Test func aStoreThatIsCreatedAgainAfterAPlanWasAppliedStartsFromTheDefaultPlan() async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let document = try DefinitionsDocument.data(
            for: Planned.definitions(plans: [goldPath, errorPath], defaultPlan: "plan-gold")
        )
        let store = try DefinitionStore(storage: storage)
        let imported = try await store.importDocument(document)
        let file = try Data(contentsOf: directory.file())
        try await store.applyPlan(named: "Error path")
        #expect(await store.definitions != imported)

        let relaunched = try DefinitionStore(storage: storage)

        #expect(await relaunched.definitions == imported)
        #expect(try await relaunched.definitions.services == Planned.goldServices())
        #expect(try Data(contentsOf: directory.file()) == file)
    }

    // The error of a plan that does not exist

    @Test func applyingAPlanThrowsNothingButTheErrorOfAPlanThatDoesNotExist() async throws {
        let store = try store(holding: stated)

        do {
            try await store.applyPlan(named: "Silver path")
            Issue.record("A plan was applied that the definitions do not hold.")
        } catch {
            let failure: PlanNotFound = error
            #expect(failure == .name("Silver path"))
        }
        do {
            try await store.applyPlan(.named("plan-gone"))
            Issue.record("A plan was applied that the definitions do not hold.")
        } catch let failure as PlanNotFound {
            #expect(try failure == .identifier(.named("plan-gone")))
        }
    }

    @Test func theErrorOfAPlanThatDoesNotExistStatesTheIdentifierOrTheName() throws {
        let identifier = try PlanNotFound.identifier(.named("no-such-plan"))
        let name = PlanNotFound.name(" Silver path ")

        #expect(identifier.description == "No plan has the identifier no-such-plan.")
        #expect(identifier.localizedDescription == "No plan has the identifier no-such-plan.")
        #expect("\(identifier)" == "No plan has the identifier no-such-plan.")
        #expect(name.description == "No plan has the name ' Silver path '.")
        #expect(name.localizedDescription == "No plan has the name ' Silver path '.")
        #expect(identifier != name)
    }
}
