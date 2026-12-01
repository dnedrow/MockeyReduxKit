import Foundation
@testable import MockeyReduxLib
import Testing

/// The picks of single settings of a service: the scenarios of "Picking a setting of a service" and "Which
/// service and which scenario a pick names" of the specification `service-picks`, what a storage of the
/// caller is given for a pick, and what becomes of a pick that cannot be saved. The cases that designate a
/// default scenario and that name a service that does not exist are those of `ScenarioChangesTest` and
/// `ServiceChangesTest` of Mockey Redux.
struct DefinitionStorePickTests {
    private let customers: ServiceID
    private let orders: ServiceID
    private let gold: ScenarioID
    private let silver: ScenarioID

    init() throws {
        customers = try Picking.customers()
        orders = try Picking.orders()
        gold = try Picking.scenario("gold")
        silver = try Picking.scenario("silver")
    }

    /// Returns a store that starts with the three services of the tests of plans, with `Customers` in the
    /// given mode. `Customers` has the default scenario `silver` and a delay of 250 ms.
    private func store(customersMode: ResponseMode = .static) throws -> DefinitionStore {
        let services = try [Planned.customers(mode: customersMode), Planned.orders(), Planned.billing()]
        return try DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: services)))
    }

    // Picking a setting of a service

    @Test func aDefaultScenarioIsPicked() async throws {
        let store = try store()

        let picked = try await store.pickDefaultScenario(gold, for: customers)

        #expect(try picked == Planned.customers(mode: .static, delay: 250, defaultScenario: "gold"))
        #expect(await store.definitions.services.first == picked)
    }

    @Test func aResponseModeIsPicked() async throws {
        let store = try store(customersMode: .proxy)

        let picked = try await store.pickResponseMode(.static, for: customers)

        #expect(try picked == Planned.customers(mode: .static, delay: 250, defaultScenario: "silver"))
        #expect(await store.definitions.services.first == picked)
    }

    @Test func aDelayIsPicked() async throws {
        let store = try store()

        let picked = try await store.pickDelay(milliseconds: 500, for: customers)

        #expect(try picked == Planned.customers(mode: .static, delay: 500, defaultScenario: "silver"))
        #expect(await store.definitions.services.first == picked)
    }

    @Test func aPickChangesNothingElseOfItsServiceAndNothingElseOfTheDefinitions() async throws {
        let full = try Sample.full()
        let stated = try Definitions(
            services: full.services,
            plans: full.plans + [Mock.plan("Error path")],
            twists: full.twists,
            settings: full.settings
        )
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(stated))
        let before = await store.definitions
        #expect(before.settings.defaultPlanID?.rawValue == "plan-gold")
        #expect(before.settings.enabledTwistID != nil)

        try await store.pickDelay(milliseconds: 500, for: .named("svc-customers"))

        let after = await store.definitions
        #expect(try after.services.first == Sample.customers(responseMode: .static, delayMillis: 500))
        #expect(after.services.first?.id == before.services.first?.id)
        #expect(after.services.first?.realURLs == before.services.first?.realURLs)
        #expect(after.services.first?.tags == before.services.first?.tags)
        #expect(after.services.first?.errorScenarioID == before.services.first?.errorScenarioID)
        #expect(after.services.first?.scenarios == before.services.first?.scenarios)
        #expect(after.services.last == before.services.last)
        #expect(after.plans == before.plans)
        #expect(after.plans.map(\.name) == ["Gold path", "Error path"])
        #expect(after.twists == before.twists)
        #expect(after.settings == before.settings)
    }

    @Test func aPickOfAnotherSettingAndAPickForAnotherServiceLeaveAnEarlierPickAsItIs() async throws {
        let store = try store()
        try await store.pickDefaultScenario(gold, for: customers)

        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.pickDelay(milliseconds: 500, for: orders)

        #expect(try await store.definitions.services == [
            Planned.customers(mode: .static, delay: 500, defaultScenario: "gold"),
            Planned.orders(delay: 500),
            Planned.billing()
        ])
    }

    @Test func aLaterPickOfTheSameSettingCounts() async throws {
        let store = try store()
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.pickDelay(milliseconds: 0, for: customers)

        #expect(await store.definitions.services.first?.delayMillis == 0)
    }

    // Which service and which scenario a pick names

    @Test func anIdentifierThatNoServiceHasFailsAndLeavesTheDefinitionsAsTheyWere() async throws {
        let store = try store()
        let before = await store.snapshot
        let gone = try ServiceID.named("svc-gone")

        let failures = [
            await #expect(throws: ServiceNotFound.self) { try await store.pickDelay(milliseconds: 500, for: gone) },
            await #expect(throws: ServiceNotFound.self) { try await store.pickResponseMode(.proxy, for: gone) },
            await #expect(throws: ServiceNotFound.self) { try await store.pickDefaultScenario(gold, for: gone) }
        ]

        #expect(failures == Array(repeating: ServiceNotFound(id: gone), count: 3))
        #expect(failures.first??.description == "No service has the identifier svc-gone.")
        #expect(await store.definitions == before.definitions)
        #expect(await store.revision == before.revision)
    }

    @Test func aScenarioOfAnotherServiceIsNotPicked() async throws {
        let store = try store()
        let before = await store.snapshot
        let ofOrders = try Picking.scenario("ok")

        let failure = await #expect(throws: ScenarioNotFound.self) {
            try await store.pickDefaultScenario(ofOrders, for: customers)
        }

        #expect(failure == ScenarioNotFound(id: ofOrders, serviceID: customers))
        #expect(failure?.description == "The service has no scenario with the identifier scn-ok.")
        #expect(await store.definitions == before.definitions)
        #expect(await store.definitions.services.first?.defaultScenarioID == silver)
        #expect(await store.revision == before.revision)
    }

    @Test func anIdentifierThatNoScenarioHasFailsAndLeavesTheDefinitionsAsTheyWere() async throws {
        let store = try store()
        let before = await store.definitions
        let gone = try ScenarioID.named("scn-gone")

        let failure = await #expect(throws: ScenarioNotFound.self) {
            try await store.pickDefaultScenario(gone, for: customers)
        }

        #expect(failure == ScenarioNotFound(id: gone, serviceID: customers))
        #expect(failure?.description == "The service has no scenario with the identifier scn-gone.")
        #expect(await store.definitions == before)
    }

    @Test func ofSeveralServicesWithOneIdentifierTheFirstIsPickedFor() async throws {
        let shared = try ServiceID.named("svc-customers")
        let first = Service(id: shared, name: "Customers", mockURL: "customer/{id}", delayMillis: 250)
        let second = Service(id: shared, name: "Clients", mockURL: "client/{id}", delayMillis: 250)
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: [first, second])))

        let picked = try await store.pickDelay(milliseconds: 500, for: shared)

        #expect(picked.name == "Customers")
        #expect(await store.definitions.services.map(\.delayMillis) == [500, 250])
        #expect(await store.definitions.services.last == second)
    }

    // What a storage is given for a pick

    @Test func aStorageOfTheCallerIsGivenTheRecordOfAPickAndNoDefinitions() async throws {
        let stated = try Picking.definitions()
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)

        try await store.pickDelay(milliseconds: 500, for: customers)

        #expect(storage.recordSaves.count == 1)
        #expect(Picking.picks(in: storage.record) == Picking.picks(PickedSettings(delayMillis: 500), for: customers))
        #expect(try storage.record == Picking.record(Picking.picks(PickedSettings(delayMillis: 500), for: customers), for: stated))
        #expect(storage.saves.isEmpty)
        #expect(storage.held == stated)
    }

    @Test func aStorageOfTheCallerIsGivenAllPicksWithEveryPick() async throws {
        let storage = try RecordingStorage(holding: Picking.definitions())
        let store = try DefinitionStore(storage: storage)

        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.pickDefaultScenario(silver, for: customers)
        try await store.pickResponseMode(.static, for: orders)

        var all = Picks()
        all.add(PickedSettings(defaultScenarioID: silver, delayMillis: 500), for: customers)
        all.add(PickedSettings(responseMode: .static), for: orders)
        #expect(storage.recordSaves.count == 3)
        #expect(Picking.picks(in: storage.record) == all)
        #expect(storage.saves.isEmpty)
    }

    @Test func aStorageOfTheCallerThatGivesBackItsRecordMakesAPickLastUntilTheNextStart() async throws {
        let storage = try RecordingStorage(holding: Picking.definitions())
        try await DefinitionStore(storage: storage).pickDelay(milliseconds: 500, for: customers)

        let started = try DefinitionStore(storage: storage)

        let customers = try Planned.customers(mode: .static, delay: 500, defaultScenario: "gold")
        #expect(try await started.definitions == Picking.loaded(customers: customers))
    }

    @Test func aPickOfTheSettingThatItsServiceHasAlreadyIsRememberedAsWell() async throws {
        let storage = try RecordingStorage(holding: Picking.definitions())
        let store = try DefinitionStore(storage: storage)
        let before = await store.definitions

        try await store.pickDelay(milliseconds: 250, for: customers)

        #expect(await store.definitions == before)
        #expect(Picking.picks(in: storage.record) == Picking.picks(PickedSettings(delayMillis: 250), for: customers))
    }

    @Test func aPickInAStoreWithoutAStorageCountsAndIsKeptInMemoryOnly() async throws {
        let store = try DefinitionStore()
        try await store.importDocument(Picking.document(Picking.definitions()))

        try await store.pickDelay(milliseconds: 500, for: customers)

        #expect(await store.definitions.services.first?.delayMillis == 500)
        #expect(try await DefinitionStore().definitions == Definitions.empty)
    }

    // A pick is saved before it is acknowledged

    @Test func aPickThatCannotBeSavedFailsAndIsNotApplied() async throws {
        let storage = try RecordingStorage(holding: Picking.definitions(), refusesToSaveRecords: true)
        let store = try DefinitionStore(storage: storage)
        let before = await store.snapshot

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.pickDelay(milliseconds: 500, for: customers)
        }

        #expect(failure?.message == "The storage refuses to save a record.")
        #expect(await store.definitions == before.definitions)
        #expect(await store.definitions.services.first?.delayMillis == 250)
        #expect(await store.revision == before.revision)
        #expect(storage.record == nil)
        #expect(try await DefinitionStore(storage: storage).definitions == before.definitions)
    }

    @Test func aPickThatCannotBeSavedLeavesTheEarlierPicksAsTheyWere() async throws {
        let storage = try RecordingStorage(holding: Picking.definitions())
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        let record = storage.record
        storage.stopSavingRecords()

        await #expect(throws: StorageFailure.self) {
            try await store.pickResponseMode(.proxy, for: customers)
        }
        await #expect(throws: StorageFailure.self) {
            try await store.pickDefaultScenario(silver, for: customers)
        }

        #expect(try await store.definitions.services.first == Planned.customers(mode: .static, delay: 500, defaultScenario: "gold"))
        #expect(storage.record == record)
    }

    // The revision

    @Test func theRevisionRisesWithEachPickAlsoWithOneThatChangesNothing() async throws {
        let store = try store()
        var revisions = [await store.revision]

        try await store.pickDelay(milliseconds: 500, for: customers)
        revisions.append(await store.revision)
        try await store.pickDelay(milliseconds: 500, for: customers)
        revisions.append(await store.revision)
        try await store.pickResponseMode(.proxy, for: orders)
        revisions.append(await store.revision)
        try await store.pickDefaultScenario(gold, for: customers)
        revisions.append(await store.revision)

        #expect(revisions == [0, 1, 2, 3, 4])
    }

    @Test func aSnapshotAfterAPickGivesTheDefinitionsWithThePickAndTheirRevision() async throws {
        let store = try store()
        let first = await store.snapshot

        let picked = try await store.pickDefaultScenario(gold, for: customers)
        let second = await store.snapshot

        #expect(first.definitions.services.first?.defaultScenarioID == silver)
        #expect(second.definitions.services.first == picked)
        #expect(second.revision == first.revision + 1)
    }
}
