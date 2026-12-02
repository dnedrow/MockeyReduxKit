import DeviceMockeyLib
import Foundation
import os
import Testing

/// The scenarios of the specification `definition-storage` in which a plan takes effect while other tasks
/// read the current definitions or import a document: no reader sees a change that is half done.
struct DefinitionStorePlanConcurrencyTests {
    private let errorPath: Plan

    /// The definitions of the document that the tests import. Their default plan, `Customers only`, has an
    /// item for `Customers` and none for `Orders`, so a plan that was applied during an import would show.
    private let stated: Definitions

    /// What an import of the document makes current: `Customers` has the settings of the default plan.
    private let imported: Definitions

    /// What the import makes current, with `Error path` applied to it.
    private let importedWithErrorPath: Definitions

    init() throws {
        errorPath = try Planned.errorPath()
        let customersOnly = try Mock.plan("Customers only", items: [Planned.goldItem])
        let plans = [customersOnly, errorPath]
        let settings = Settings(defaultPlanID: customersOnly.id)
        stated = try Planned.definitions(plans: plans, defaultPlan: customersOnly.id.rawValue)
        imported = try Definitions(
            services: [
                Planned.customers(mode: .static, delay: 0, defaultScenario: "gold"),
                Planned.orders(),
                Planned.billing()
            ],
            plans: plans,
            settings: settings
        )
        importedWithErrorPath = try Definitions(
            services: [
                Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold"),
                Planned.orders(mode: .static, delay: 0, defaultScenario: "failed"),
                Planned.billing()
            ],
            plans: plans,
            settings: settings
        )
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

    @Test func noReadDuringAnImportGivesTheDefinitionsOfTheDocumentWithoutItsDefaultPlan() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.small()))
        let documents = try [Fixture.small.data, Fixture.full.data]
        #expect(try Sample.full().services.first?.responseMode == .dynamic)

        let seen = try await definitionsSeen(in: store) {
            for round in 0..<200 {
                _ = try await store.importDocument(documents[round % documents.count])
            }
        }

        let customers = seen.flatMap(\.services).filter { $0.name == "Customers" }
        #expect(customers.isEmpty == false)
        #expect(customers.allSatisfy { $0.responseMode == .static })
        #expect(try seen.contains(Sample.full()) == false)
        #expect(try seen.isSubset(of: [Sample.small(), Sample.fullWithDefaultPlanApplied()]))
    }

    @Test func everyReadWhileAPlanIsAppliedGivesTheServicesFromBeforeThePlanOrWithTheSettingsOfTheirItems()
    async throws {
        let before = try Planned.definitions(plans: [Planned.goldPath(), errorPath])
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(before))

        let seen = try await definitionsSeen(in: store) {
            for round in 0..<400 {
                _ = try await store.applyPlan(named: round.isMultiple(of: 2) ? "Gold path" : "Error path")
            }
        }

        let complete: Set<[Service]> = try [
            before.services,
            Planned.goldServices(),
            importedWithErrorPath.services
        ]
        #expect(Set(seen.map(\.services)).isSubset(of: complete))
        #expect(seen.allSatisfy { $0.plans == before.plans && $0.settings == before.settings })
    }

    @Test(arguments: 0..<25)
    func aPlanAndAnImportAtTheSameTimeGiveTheDefinitionsOfTheImportWithOrWithoutThePlan(round: Int) async throws {
        let before = try Definitions(services: [Planned.orders(mode: .proxy)], plans: [errorPath])
        let storage = RecordingStorage(holding: before)
        let store = try DefinitionStore(storage: storage)
        let document = try DefinitionsDocument.data(for: stated)

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                _ = try await store.applyPlan(named: "Error path")
            }
            group.addTask {
                _ = try await store.importDocument(document)
            }
            try await group.waitForAll()
        }

        let current = await store.definitions
        #expect([imported, importedWithErrorPath].contains(current))
        #expect(storage.saves == [stated])
    }

    @Test func everyReadWhilePlansAndImportsTakeEffectGivesAnImportWithOrWithoutThePlan() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(stated))
        let document = try DefinitionsDocument.data(for: stated)

        let seen = try await definitionsSeen(in: store) {
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask {
                    for _ in 0..<200 {
                        _ = try await store.importDocument(document)
                    }
                }
                group.addTask {
                    for _ in 0..<200 {
                        _ = try await store.applyPlan(named: "Error path")
                    }
                }
                try await group.waitForAll()
            }
        }

        #expect(seen.isSubset(of: [imported, importedWithErrorPath]))
        #expect(seen.contains(stated) == false)
    }
}
