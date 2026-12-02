@testable import DeviceMockeyLib
import Foundation
import Testing

/// The picks of plans: the scenarios of "Picking a plan" and "What the pick of a plan remembers" of the
/// specification `service-picks`, and the scenario "Storage after a plan was picked" of the specification
/// `service-plans`. Picking a plan changes the current definitions as applying it does, and it remembers the
/// settings that the items of the plan gave to services.
struct DefinitionStorePlanPickTests {
    private let directory: TemporaryDirectory
    private let customers: ServiceID
    private let orders: ServiceID

    /// The definitions of the tests, which designate no default plan: the three services, and the plans
    /// `Gold path` and `Error path`. `Error path` puts `Customers` into dynamic mode with the default
    /// scenario `silver` and a delay of 70 ms.
    private let stated: Definitions

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
        customers = try Picking.customers()
        orders = try Picking.orders()
        stated = try Picking.definitions(defaultPlan: nil)
    }

    /// Returns a store that starts with the given definitions, or with those of the tests.
    private func store(holding definitions: Definitions? = nil) throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(definitions ?? stated))
    }

    /// Returns a store with file storage for the file of the tests, after it imported the given definitions, or those
    /// of the tests.
    private func storeAfterAnImport(of definitions: Definitions? = nil) async throws -> DefinitionStore {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(definitions ?? stated))
        return store
    }

    /// Returns the services of a store that starts with file storage for the file of the tests, as an app has
    /// them when it starts again.
    private func servicesAfterARelaunch() async throws -> [Service] {
        try await DefinitionStore(storage: storage).definitions.services
    }

    /// Returns the definitions of the tests with one more plan, which has the given items.
    private func definitions(withThePlan name: String, items: [PlanItem]) throws -> Definitions {
        try Definitions(services: stated.services, plans: stated.plans + [Mock.plan(name, items: items)])
    }

    // Picking a plan

    @Test func aPlanIsPickedByItsNameWithoutRegardToLetterCaseAndSurroundingWhitespace() async throws {
        let store = try store()

        let report = try await store.pickPlan(named: " error PATH ")

        #expect(try await store.definitions.services.first == Planned.customers(mode: .dynamic, delay: 70))
        #expect(try report.plan == Picking.errorPath())
        #expect(report.skippedItems.isEmpty)
        #expect(report.unresolvedScenarios.isEmpty)
    }

    @Test func aPlanIsPickedByItsIdentifier() async throws {
        let store = try store()

        let report = try await store.pickPlan(.named("plan-error"))

        #expect(try await store.definitions.services == [
            Planned.customers(mode: .dynamic, delay: 70),
            Planned.orders(),
            Planned.billing()
        ])
        #expect(try report.plan == Picking.errorPath())
    }

    @Test func pickingAPlanChangesTheDefinitionsAndGivesTheReportAsApplyingItDoes() async throws {
        let mixed = try definitions(withThePlan: "Mixed", items: [
            PlanItem(serviceName: "Billing", responseMode: .static, delayMillis: 30),
            PlanItem(serviceName: "Shipping", scenarioName: "ok"),
            PlanItem(serviceName: "Orders", scenarioName: "late", responseMode: .static)
        ])
        let picking = try store(holding: mixed)
        let applying = try store(holding: mixed)

        for name in ["Gold path", "Mixed", "Error path", "Mixed"] {
            let picked = try await picking.pickPlan(named: name)
            let applied = try await applying.applyPlan(named: name)

            #expect(picked == applied)
            #expect(await picking.definitions == applying.definitions)
        }
    }

    @Test func aPlanWithItemsThatCannotBeAppliedIsPickedAsFarAsItCanBe() async throws {
        let store = try store(holding: definitions(withThePlan: "Partly", items: [
            PlanItem(serviceName: "Shipping", scenarioName: "ok", responseMode: .static),
            PlanItem(serviceName: "Customers", scenarioName: "platinum", responseMode: .dynamic, delayMillis: 70)
        ]))

        let report = try await store.pickPlan(named: "Partly")

        #expect(try await store.definitions.services.first == Planned.customers(mode: .dynamic, delay: 70))
        #expect(report.skippedItems.map(\.serviceName) == ["Shipping"])
        #expect(report.unresolvedScenarios == [UnresolvedScenario(serviceName: "Customers", scenarioName: "platinum")])
    }

    @Test func aPlanThatDoesNotExistFailsAndLeavesTheDefinitionsThePicksAndTheStorageAsTheyWere() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        let before = await store.snapshot
        let record = storage.record

        let byName = await #expect(throws: PlanNotFound.self) {
            try await store.pickPlan(named: "Silver path")
        }
        let byIdentifier = await #expect(throws: PlanNotFound.self) {
            try await store.pickPlan(.named("plan-gone"))
        }

        #expect(byName == .name("Silver path"))
        #expect(byName?.description == "No plan has the name 'Silver path'.")
        #expect(try byIdentifier == .identifier(.named("plan-gone")))
        #expect(await store.definitions == before.definitions)
        #expect(await store.revision == before.revision)
        #expect(storage.record == record)
        #expect(storage.recordSaves.count == 1)
    }

    @Test func theRevisionRisesWithEachPlanThatWasPicked() async throws {
        let store = try store()

        try await store.pickPlan(named: "Gold path")
        try await store.pickPlan(named: "Gold path")

        #expect(await store.revision == 2)
    }

    // What the pick of a plan remembers

    @Test func thePickOfAPlanIsThereAgainAfterARelaunch() async throws {
        let store = try await storeAfterAnImport()

        try await store.pickPlan(named: "Error path")

        #expect(try await servicesAfterARelaunch() == [
            Planned.customers(mode: .dynamic, delay: 70),
            Planned.orders(),
            Planned.billing()
        ])
    }

    @Test func aPickedPlanCountsInThePlaceOfTheDefaultPlanAfterARelaunch() async throws {
        let store = try await storeAfterAnImport(of: Picking.definitions())
        #expect(try await store.definitions == Picking.loaded())

        try await store.pickPlan(named: "Error path")

        let customers = try Planned.customers(mode: .dynamic, delay: 70)
        #expect(try await DefinitionStore(storage: storage).definitions == Picking.loaded(customers: customers))
    }

    @Test func anItemWithoutAScenarioNameLeavesAnEarlierPickOfTheDefaultScenarioAsItIs() async throws {
        let items = [PlanItem(serviceName: "Customers", responseMode: .dynamic, delayMillis: 100)]
        let store = try await storeAfterAnImport(of: definitions(withThePlan: "By request", items: items))
        try await store.pickDefaultScenario(Picking.scenario("gold"), for: customers)

        try await store.pickPlan(named: "By request")

        let picked = try Planned.customers(mode: .dynamic, delay: 100, defaultScenario: "gold")
        #expect(await store.definitions.services.first == picked)
        #expect(try await servicesAfterARelaunch().first == picked)
    }

    @Test func anItemThatNamesNoScenarioOfItsServiceLeavesAnEarlierPickOfTheDefaultScenarioAsItIs() async throws {
        let items = [PlanItem(serviceName: "Customers", scenarioName: "platinum", responseMode: .dynamic, delayMillis: 100)]
        let store = try await storeAfterAnImport(of: definitions(withThePlan: "Platinum", items: items))
        try await store.pickDefaultScenario(Picking.scenario("gold"), for: customers)

        try await store.pickPlan(named: "Platinum")

        let picked = try Planned.customers(mode: .dynamic, delay: 100, defaultScenario: "gold")
        #expect(try await servicesAfterARelaunch().first == picked)
    }

    @Test func aServiceThatThePlanDoesNotNameKeepsItsPicks() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: orders)

        try await store.pickPlan(named: "Error path")

        #expect(try await servicesAfterARelaunch() == [
            Planned.customers(mode: .dynamic, delay: 70),
            Planned.orders(delay: 500),
            Planned.billing()
        ])
    }

    @Test func aSkippedItemPicksNothing() async throws {
        let items = [PlanItem(serviceName: "Shipping", scenarioName: "ok", responseMode: .static, delayMillis: 9)]
        let store = try await storeAfterAnImport(of: definitions(withThePlan: "Elsewhere", items: items))
        let imported = await store.definitions

        let report = try await store.pickPlan(named: "Elsewhere")

        #expect(report.skippedItems.map(\.serviceName) == ["Shipping"])
        #expect(await store.definitions == imported)
        #expect(try await DefinitionStore(storage: storage).definitions == imported)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
    }

    @Test func aPickedPlanRemembersTheSettingsOfItsItemsAndNotThePlan() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)

        try await store.pickPlan(named: "Gold path")

        let ofTheItem = try PickedSettings(defaultScenarioID: Picking.scenario("gold"), responseMode: .static, delayMillis: 250)
        #expect(Picking.picks(in: storage.record) == Picking.picks(ofTheItem, for: customers))
    }

    @Test func ofSeveralItemsForOneServiceTheLastIsRemembered() async throws {
        let twice = try definitions(withThePlan: "Twice", items: [
            PlanItem(serviceName: "Customers", scenarioName: "gold", responseMode: .static, delayMillis: 100),
            PlanItem(serviceName: "Customers", responseMode: .dynamic, delayMillis: 300)
        ])
        let store = try await storeAfterAnImport(of: twice)

        try await store.pickPlan(named: "Twice")

        let picked = try Planned.customers(mode: .dynamic, delay: 300, defaultScenario: "gold")
        #expect(await store.definitions.services.first == picked)
        #expect(try await servicesAfterARelaunch().first == picked)
    }

    // Storage after a plan was picked

    @Test func theStorageIsGivenARecordOfPicksAndNoDefinitionsWhenAPlanIsPicked() async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(stated))
        let savesOfTheImport = storage.saves
        let recordSavesOfTheImport = storage.recordSaves.count

        try await store.pickPlan(named: "Error path")

        #expect(storage.saves == savesOfTheImport)
        #expect(storage.saves == [stated])
        #expect(storage.held == stated)
        #expect(storage.recordSaves.count == recordSavesOfTheImport + 1)
        #expect(Picking.picks(in: storage.record)?.isEmpty == false)
        #expect(await store.definitions != stated)
    }

    @Test func aPlanThatCannotBeRememberedIsNotPicked() async throws {
        let storage = RecordingStorage(holding: stated, refusesToSaveRecords: true)
        let store = try DefinitionStore(storage: storage)

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.pickPlan(named: "Error path")
        }

        #expect(failure?.message == "The storage refuses to save a record.")
        #expect(await store.definitions == stated)
        #expect(await store.revision == 0)
    }
}
