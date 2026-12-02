@testable import DeviceMockeyLib
import Foundation
import Testing

/// Taking the picks back, and how picks and the plans that a caller applies stay apart: the scenarios of
/// "Taking all picks back" and "A plan that a caller applies is no pick" of the specification
/// `service-picks`, and the scenarios of `service-plans` and `definition-storage` that are about both.
struct DefinitionStoreResetPicksTests {
    private let directory: TemporaryDirectory
    private let customers: ServiceID
    private let orders: ServiceID

    /// The definitions of the tests: the three services, and the plans `Gold path`, which is the default
    /// plan, and `Error path`. A load puts `Customers` into static mode with the default scenario `gold`
    /// and a delay of 250 ms.
    private let stated: Definitions

    /// The plan `Away`, whose only item puts `Customers` into proxy mode without a delay.
    private let away: Plan

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
        customers = try Picking.customers()
        orders = try Picking.orders()
        away = try Mock.plan("Away", items: [PlanItem(serviceName: "Customers")])
        let picking = try Picking.definitions()
        stated = Definitions(services: picking.services, plans: picking.plans + [away], settings: picking.settings)
    }

    /// Returns what a load of the definitions of the tests makes current, with the given service in the
    /// place of `Customers`, and the given one in the place of `Orders`.
    private func loaded(customers: Service? = nil, orders: Service? = nil) throws -> Definitions {
        let gold = try Planned.customers(mode: .static, delay: 250, defaultScenario: "gold")
        return try Definitions(
            services: [customers ?? gold, orders ?? Planned.orders(), Planned.billing()],
            plans: stated.plans,
            settings: stated.settings
        )
    }

    /// Returns a store that starts with the definitions of the tests, in memory.
    private func store() throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(stated))
    }

    /// Returns a store with file storage for the file of the tests, after it imported the definitions of the tests.
    private func storeAfterAnImport() async throws -> DefinitionStore {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(stated))
        return store
    }

    // Taking all picks back

    @Test func takingThePicksBackGivesTheDefinitionsThatTheImportGave() async throws {
        let store = try DefinitionStore()
        let imported = try await store.importDocument(Picking.document(stated))
        try await store.pickDefaultScenario(Picking.scenario("silver"), for: customers)
        try await store.pickDelay(milliseconds: 500, for: orders)
        #expect(await store.definitions != imported)

        let reset = try await store.resetPicks()

        #expect(reset == imported)
        #expect(try reset == loaded())
        #expect(await store.definitions == imported)
    }

    @Test func aPlanThatWasAppliedBeforeAPickStaysWhenThePicksAreTakenBack() async throws {
        let store = try store()
        try await store.applyPlan(named: "Away")
        try await store.pickDelay(milliseconds: 500, for: customers)
        #expect(try await store.definitions.services.first == Planned.customers(mode: .proxy, delay: 500, defaultScenario: "gold"))

        try await store.resetPicks()

        #expect(try await store.definitions.services.first == Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold"))
    }

    @Test func aPlanThatWasAppliedAfterAPickStaysWhenThePicksAreTakenBack() async throws {
        let store = try store()
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.pickResponseMode(.static, for: orders)
        try await store.applyPlan(named: "Away")

        try await store.resetPicks()

        #expect(try await store.definitions == loaded(
            customers: Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold")
        ))
        #expect(await store.definitions.services[1].responseMode == .dynamic)
    }

    @Test func aStartAfterThePicksWereTakenBackGivesTheDefinitionsThatTheImportGave() async throws {
        let store = try await storeAfterAnImport()
        let imported = await store.definitions
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.pickPlan(named: "Error path")

        try await store.resetPicks()

        #expect(try await DefinitionStore(storage: storage).definitions == imported)
        #expect(await store.definitions == imported)
    }

    @Test func takingThePicksBackWhenNothingWasPickedLeavesTheDefinitionsAsTheyWere() async throws {
        let store = try store()
        try await store.applyPlan(named: "Away")
        let before = await store.snapshot

        let reset = try await store.resetPicks()

        #expect(reset == before.definitions)
        #expect(await store.definitions == before.definitions)
        #expect(await store.revision == before.revision + 1)
    }

    @Test func thePicksOfAStartAreTakenBackAsThoseThatWereMadeSince() async throws {
        try await storeAfterAnImport().pickDelay(milliseconds: 500, for: customers)
        let relaunched = try DefinitionStore(storage: storage)
        try await relaunched.pickResponseMode(.proxy, for: orders)
        #expect(await relaunched.definitions.services.first?.delayMillis == 500)

        try await relaunched.resetPicks()

        #expect(try await relaunched.definitions == loaded())
        #expect(try await DefinitionStore(storage: storage).definitions == loaded())
    }

    @Test func aPickAfterThePicksWereTakenBackIsTheOnlyOneThatCounts() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.resetPicks()

        try await store.pickResponseMode(.proxy, for: orders)

        #expect(try await DefinitionStore(storage: storage).definitions == loaded(orders: Planned.orders(mode: .proxy)))
    }

    @Test func aPickedPlanIsTakenBackAndAnAppliedPlanStays() async throws {
        let store = try store()
        try await store.pickPlan(named: "Error path")
        try await store.applyPlan(named: "Away")

        try await store.resetPicks()

        #expect(try await store.definitions.services.first == Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold"))
    }

    // A plan that a caller applies is no pick

    @Test func aPlanThatIsAppliedAfterAPickChangesThePickedSetting() async throws {
        let store = try store()
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.applyPlan(named: "Away")

        #expect(await store.definitions.services.first?.delayMillis == 0)
    }

    @Test func aPickCountsAgainAfterARelaunchWhenAPlanWasAppliedOverIt() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.applyPlan(named: "Away")
        #expect(await store.definitions.services.first?.delayMillis == 0)

        let relaunched = try DefinitionStore(storage: storage)

        #expect(try await relaunched.definitions == loaded(
            customers: Planned.customers(mode: .static, delay: 500, defaultScenario: "gold")
        ))
    }

    @Test func aPickRemembersThePickedSettingOnlyAndNotWhatAPlanGaveToItsService() async throws {
        let silverAway = PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .proxy)
        let plans = try stated.plans + [Mock.plan("Silver away", items: [silverAway])]
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(Definitions(services: stated.services, plans: plans, settings: stated.settings)))
        try await store.applyPlan(named: "Silver away")
        #expect(try await store.definitions.services.first == Planned.customers(mode: .proxy, delay: 0))

        try await store.pickDelay(milliseconds: 500, for: customers)

        let relaunched = try await DefinitionStore(storage: storage).definitions
        #expect(try await store.definitions.services.first == Planned.customers(mode: .proxy, delay: 500))
        #expect(try relaunched.services.first == Planned.customers(mode: .static, delay: 500, defaultScenario: "gold"))
    }

    @Test func aPickAfterAPlanWasAppliedLeavesEverySettingThatItDoesNotPickAsThePlanPutIt() async throws {
        let store = try store()
        try await store.applyPlan(named: "Away")

        let picked = try await store.pickDelay(milliseconds: 500, for: customers)

        #expect(picked.delayMillis == 500)
        #expect(picked.responseMode == .proxy)
        #expect(await store.definitions.services.first == picked)
    }

    @Test func takingThePicksBackLeavesWhatAPlanGaveToAServiceThatHasNoPick() async throws {
        let store = try store()
        try await store.applyPlan(named: "Away")
        try await store.pickResponseMode(.static, for: orders)

        try await store.resetPicks()

        #expect(await store.definitions.services.first?.responseMode == .proxy)
        #expect(await store.definitions.services[1].responseMode == .dynamic)
    }

    @Test func applyingAPlanGivesTheStorageNothingAlsoForAStoreThatHasPicks() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        let record = storage.record

        try await store.applyPlan(named: "Away")
        try await store.applyPlan(.named("plan-error"))

        #expect(storage.saves.isEmpty)
        #expect(storage.recordSaves.count == 1)
        #expect(storage.record == record)
    }

    @Test func applyingAPlanStillFailsForOneReasonOnly() async throws {
        let store = try store()
        let byName: (DefinitionStore) async throws(PlanNotFound) -> PlanApplyReport = { store in
            try await store.applyPlan(named: "Silver path")
        }
        let byIdentifier: (DefinitionStore, PlanID) async throws(PlanNotFound) -> PlanApplyReport = { store, id in
            try await store.applyPlan(id)
        }

        await #expect(throws: PlanNotFound.name("Silver path")) {
            try await byName(store)
        }
        #expect(try await byIdentifier(store, .named("plan-error")).plan == Picking.errorPath())
    }

    // Saving, and what the storage holds

    @Test func picksThatCannotBeTakenBackStayAsTheyWere() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        let before = await store.snapshot
        let record = storage.record
        storage.stopSaving()

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.resetPicks()
        }

        #expect(failure?.message == "The storage refuses to save a record.")
        #expect(await store.definitions == before.definitions)
        #expect(await store.definitions.services.first?.delayMillis == 500)
        #expect(await store.revision == before.revision)
        #expect(storage.record == record)
    }

    @Test func takingThePicksBackRemovesTheFileOfTheRecord() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)
        let document = try Data(contentsOf: storage.fileURL)
        #expect(directory.holds("definitions.picks.json"))

        try await store.resetPicks()

        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
        #expect(try Data(contentsOf: storage.fileURL) == document)
    }

    @Test func customStorageIsToldToKeepNoRecordAndIsGivenNoDefinitions() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        #expect(storage.record != nil)

        try await store.resetPicks()

        #expect(storage.recordSaves.count == 2)
        #expect(storage.recordSaves.last == .some(nil))
        #expect(storage.record == nil)
        #expect(storage.saves.isEmpty)
        #expect(storage.held == stated)
    }
}
