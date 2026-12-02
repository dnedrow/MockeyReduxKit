import DeviceMockeyLib
import Foundation
import os
import Testing

/// The scenarios of "Reading the picks" of the specification `service-picks`: a caller reads which settings
/// are picked for which service. The file imports the module as an app does, so it compiles only while the
/// picks can be read from outside the module.
struct DefinitionStorePickReadingTests {
    /// What the picks state for one service, as a caller reads it.
    private struct Stated: Hashable {
        var defaultScenario: ScenarioID?
        var mode: ResponseMode?
        var delay: Int?
    }

    private let customers: ServiceID
    private let orders: ServiceID
    private let gold: ScenarioID
    private let silver: ScenarioID

    /// The three services of the tests of plans with the plans `Gold path` and `Error path` of the tests of
    /// picks, which both name `Customers` only. No plan is the default plan.
    private let stated: Definitions

    init() throws {
        customers = try Picking.customers()
        orders = try Picking.orders()
        gold = try Picking.scenario("gold")
        silver = try Picking.scenario("silver")
        stated = try Picking.definitions(defaultPlan: nil)
    }

    /// Returns a store that starts with the definitions of the tests and with in-memory storage.
    private func store() throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(stated))
    }

    /// Returns what the picks state for each service that they name, read through what is public.
    private func statements(of picks: Picks) -> [ServiceID: Stated] {
        picks.settings.mapValues { picked in
            Stated(defaultScenario: picked.defaultScenarioID, mode: picked.responseMode, delay: picked.delayMillis)
        }
    }

    @Test func aPickOfOneSettingIsStatedForItsServiceAndForNoOther() async throws {
        let store = try store()
        #expect(await store.picks.isEmpty)

        try await store.pickDelay(milliseconds: 500, for: customers)

        let picks = await store.picks
        #expect(picks.isEmpty == false)
        #expect(statements(of: picks) == [customers: Stated(delay: 500)])
    }

    @Test func severalPicksForOneServiceAreAllStated() async throws {
        let store = try store()
        try await store.pickResponseMode(.static, for: customers)

        try await store.pickDelay(milliseconds: 500, for: customers)

        let picks = await store.picks
        #expect(statements(of: picks) == [customers: Stated(mode: .static, delay: 500)])
    }

    @Test func aLaterPickOfTheSameSettingIsTheOneThatIsStated() async throws {
        let store = try store()
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.pickDelay(milliseconds: 0, for: customers)

        let picks = await store.picks
        #expect(statements(of: picks) == [customers: Stated(delay: 0)])
    }

    @Test func nothingIsStatedWhenNothingWasPickedSinceADocumentWasImported() async throws {
        let store = try DefinitionStore()
        try await store.importDocument(DefinitionsDocument.data(for: stated))

        let picks = await store.picks

        #expect(picks.isEmpty)
        #expect(picks.settings.isEmpty)
        #expect(picks == .empty)
    }

    @Test func aPickedPlanIsStatedAsTheSettingsOfItsItemsThatNameAService() async throws {
        let errorPath = try Mock.plan("Error path", items: [
            PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .dynamic, delayMillis: 70),
            PlanItem(serviceName: "Shipping")
        ])
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Planned.definitions(plans: [errorPath])))

        let report = try await store.pickPlan(named: "Error path")

        let picks = await store.picks
        #expect(report.skippedItems.map(\.serviceName) == ["Shipping"])
        #expect(statements(of: picks) == [customers: Stated(defaultScenario: silver, mode: .dynamic, delay: 70)])
    }

    @Test func aPlanThatIsAppliedIsNotStated() async throws {
        let store = try store()

        try await store.applyPlan(named: "Gold path")

        #expect(await store.picks.isEmpty)
        #expect(await store.definitions.services.first?.responseMode == .static)
    }

    @Test func aPlanThatIsAppliedOverAPickChangesTheDefinitionsAndNotWhatIsStated() async throws {
        let noDelay = try Mock.plan("No delay", items: [PlanItem(serviceName: "Customers", delayMillis: 0)])
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Planned.definitions(plans: [noDelay])))
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.applyPlan(named: "No delay")

        let picks = await store.picks
        #expect(statements(of: picks) == [customers: Stated(delay: 500)])
        #expect(await store.definitions.services.first?.delayMillis == 0)
    }

    @Test func nothingIsStatedAfterThePicksWereTakenBack() async throws {
        let store = try store()
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.resetPicks()

        #expect(await store.picks.isEmpty)
    }

    @Test func nothingIsStatedAfterADocumentWasImported() async throws {
        let store = try store()
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.importDocument(DefinitionsDocument.data(for: stated))

        #expect(await store.picks.isEmpty)
    }

    @Test func aStartStatesThePicksOfItsFile() async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let first = try DefinitionStore(storage: storage)
        try await first.importDocument(DefinitionsDocument.data(for: stated))
        try await first.pickDefaultScenario(gold, for: customers)

        let relaunched = try DefinitionStore(storage: storage)

        let picks = await relaunched.picks
        #expect(statements(of: picks) == [customers: Stated(defaultScenario: gold)])
    }

    @Test func aStartStatesNothingWhenThePicksWereMadeForOtherDefinitions() async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let first = try DefinitionStore(storage: storage)
        try await first.importDocument(DefinitionsDocument.data(for: stated))
        try await first.pickDelay(milliseconds: 500, for: customers)
        let replaced = try Definitions(services: [Planned.customers(delay: 100), Planned.orders(), Planned.billing()])
        try DefinitionsDocument.data(for: replaced).write(to: directory.file())

        let relaunched = try DefinitionStore(storage: storage)

        #expect(await relaunched.picks.isEmpty)
        #expect(await relaunched.definitions == replaced)
    }

    @Test func aPickThatFailsLeavesWhatIsStatedAsItWas() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 250, for: customers)
        storage.stopSaving()

        await #expect(throws: StorageFailure.self) {
            try await store.pickDelay(milliseconds: 500, for: customers)
        }

        let picks = await store.picks
        #expect(statements(of: picks) == [customers: Stated(delay: 250)])
    }

    @Test func readingThePicksChangesNothing() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        let before = await store.definitions

        let first = await store.picks
        let second = await store.picks

        #expect(first == second)
        #expect(await store.definitions == before)
        #expect(storage.saves.isEmpty)
        #expect(storage.recordSaves.count == 1)
    }

    @Test func everyReadWhileAPlanIsPickedGivesThePicksFromBeforeThePlanOrThoseOfBothServices() async throws {
        let definitions = try Planned.definitions(plans: [Planned.goldPath()])
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(definitions))
        let finished = OSAllocatedUnfairLock(initialState: false)

        let seen = try await withThrowingTaskGroup(of: Set<Picks>.self) { group in
            for _ in 0..<4 {
                group.addTask {
                    var seen = Set<Picks>()
                    while finished.withLock({ $0 }) == false {
                        seen.insert(await store.picks)
                    }
                    seen.insert(await store.picks)
                    return seen
                }
            }
            group.addTask {
                defer { finished.withLock { $0 = true } }
                for _ in 0..<200 {
                    _ = try await store.pickPlan(named: "Gold path")
                    _ = try await store.resetPicks()
                }
                return []
            }
            return try await group.reduce(into: Set<Picks>()) { $0.formUnion($1) }
        }

        let ofBothServices = try [
            customers: Stated(defaultScenario: gold, mode: .static, delay: 0),
            orders: Stated(defaultScenario: Picking.scenario("ok"), mode: .static, delay: 0)
        ]
        #expect(Set(seen.map(statements(of:))).isSubset(of: [[:], ofBothServices]))
    }
}
