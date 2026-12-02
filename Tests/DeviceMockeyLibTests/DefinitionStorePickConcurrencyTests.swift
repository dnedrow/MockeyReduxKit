import DeviceMockeyLib
import Foundation
import os
import Testing

/// The scenarios of "Picks take effect one at a time" of the specification `service-picks`, and the scenario
/// "A pick and an import at the same time" of `definition-storage`: no pick is lost, and no reader sees a
/// change that is half done.
struct DefinitionStorePickConcurrencyTests {
    private let customers: ServiceID
    private let orders: ServiceID

    /// The three services with the plans `Gold path` and `Error path` of the tests of plans, which both name
    /// `Customers` and `Orders`. No plan is the default plan.
    private let stated: Definitions

    /// The services as `Error path` puts them after `Gold path`: it leaves the default scenario of
    /// `Customers` as `Gold path` put it.
    private let errorServices: [Service]

    init() throws {
        customers = try Picking.customers()
        orders = try Picking.orders()
        stated = try Planned.definitions(plans: [Planned.goldPath(), Planned.errorPath()])
        errorServices = try [
            Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold"),
            Planned.orders(mode: .static, delay: 0, defaultScenario: "failed"),
            Planned.billing()
        ]
    }

    /// Reads the current definitions of the store again and again in several tasks while the work is done,
    /// and returns every value that a read gave.
    private func definitionsSeen(
        in store: DefinitionStore,
        during work: @escaping @Sendable () async throws -> Void
    ) async throws -> Set<Definitions> {
        let finished = OSAllocatedUnfairLock(initialState: false)
        return try await withThrowingTaskGroup(of: Set<Definitions>.self) { group in
            for _ in 0..<4 {
                group.addTask {
                    var seen = Set<Definitions>()
                    while finished.withLock({ $0 }) == false {
                        seen.insert(await store.definitions)
                    }
                    seen.insert(await store.definitions)
                    return seen
                }
            }
            group.addTask {
                defer { finished.withLock { $0 = true } }
                try await work()
                return []
            }
            return try await group.reduce(into: Set<Definitions>()) { $0.formUnion($1) }
        }
    }

    @Test(arguments: 0..<25)
    func twoPicksAtTheSameTimeAreBothMadeAndBothRemembered(round: Int) async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(DefinitionsDocument.data(for: stated))
        let customers = customers

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                _ = try await store.pickResponseMode(.static, for: customers)
            }
            group.addTask {
                _ = try await store.pickDelay(milliseconds: 500, for: customers)
            }
            try await group.waitForAll()
        }

        let picked = try Planned.customers(mode: .static, delay: 500)
        #expect(await store.definitions.services.first == picked)
        #expect(try await DefinitionStore(storage: storage).definitions.services.first == picked)
    }

    @Test func manyPicksAtTheSameTimeAreAllRemembered() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        let customers = customers
        let orders = orders
        let gold = try Picking.scenario("gold")

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { _ = try await store.pickResponseMode(.static, for: customers) }
            group.addTask { _ = try await store.pickDelay(milliseconds: 500, for: customers) }
            group.addTask { _ = try await store.pickDefaultScenario(gold, for: customers) }
            group.addTask { _ = try await store.pickResponseMode(.proxy, for: orders) }
            group.addTask { _ = try await store.pickDelay(milliseconds: 70, for: orders) }
            try await group.waitForAll()
        }

        let picked = try [
            Planned.customers(mode: .static, delay: 500, defaultScenario: "gold"),
            Planned.orders(mode: .proxy, delay: 70),
            Planned.billing()
        ]
        #expect(await store.definitions.services == picked)
        #expect(try await DefinitionStore(storage: storage).definitions.services == picked)
        #expect(storage.recordSaves.count == 5)
    }

    @Test func everyReadWhileAPlanIsPickedGivesTheServicesFromBeforeThePlanOrWithTheSettingsOfTheirItems()
    async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(stated))

        let seen = try await definitionsSeen(in: store) {
            for round in 0..<400 {
                _ = try await store.pickPlan(named: round.isMultiple(of: 2) ? "Gold path" : "Error path")
            }
        }

        let complete: Set<[Service]> = try [stated.services, Planned.goldServices(), errorServices]
        #expect(Set(seen.map(\.services)).isSubset(of: complete))
        #expect(seen.allSatisfy { $0.plans == stated.plans && $0.settings == stated.settings })
    }

    @Test func everyReadWhileThePicksAreTakenBackGivesTheServicesWithTheirPicksOrWithoutThem() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(stated))

        let seen = try await definitionsSeen(in: store) {
            for _ in 0..<200 {
                _ = try await store.pickPlan(named: "Gold path")
                _ = try await store.resetPicks()
            }
        }

        let complete: Set<[Service]> = try [stated.services, Planned.goldServices()]
        #expect(Set(seen.map(\.services)).isSubset(of: complete))
        #expect(await store.definitions == stated)
    }

    @Test(arguments: 0..<25)
    func aPickAndAnImportAtTheSameTimeGiveTheDefinitionsOfTheImportWithOrWithoutThePick(round: Int) async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        let imported = try Definitions(
            services: [Planned.customers(delay: 100), Planned.orders(), Planned.billing()],
            plans: stated.plans
        )
        let document = try DefinitionsDocument.data(for: imported)
        let customers = customers

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                _ = try await store.pickDelay(milliseconds: 500, for: customers)
            }
            group.addTask {
                _ = try await store.importDocument(document)
            }
            try await group.waitForAll()
        }

        let current = await store.definitions
        let withThePick = try Definitions(
            services: [Planned.customers(delay: 500), Planned.orders(), Planned.billing()],
            plans: stated.plans
        )
        #expect([imported, withThePick].contains(current))
        #expect(storage.held == imported)
        #expect(try await DefinitionStore(storage: storage).definitions == current)
    }

    @Test func everyReadWhilePicksAndImportsTakeEffectGivesAnImportWithOrWithoutThePick() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(stated))
        let document = try DefinitionsDocument.data(for: stated)
        let customers = customers
        let withThePick = try Definitions(
            services: [Planned.customers(delay: 500), Planned.orders(), Planned.billing()],
            plans: stated.plans
        )

        let seen = try await definitionsSeen(in: store) {
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask {
                    for _ in 0..<200 {
                        _ = try await store.importDocument(document)
                    }
                }
                group.addTask {
                    for _ in 0..<200 {
                        _ = try await store.pickDelay(milliseconds: 500, for: customers)
                    }
                }
                try await group.waitForAll()
            }
        }

        #expect(seen.isSubset(of: [stated, withThePick]))
    }
}
