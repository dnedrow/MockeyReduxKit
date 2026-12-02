@testable import DeviceMockeyLib
import Foundation
import Testing

/// The revision of a definition store, which counts the changes that took effect: the imports, and the plans
/// that a caller applied. An engine compiles the definitions of a store once for each revision.
struct DefinitionStoreRevisionTests {
    /// Returns a store that starts with the services of the tests of plans and the plan `Gold path`, which is
    /// no default plan.
    private func storeWithGoldPath() throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(Planned.definitions(plans: [Planned.goldPath()])))
    }

    @Test func anImportThatSucceedsChangesTheRevision() async throws {
        let store = try DefinitionStore()
        let before = await store.revision

        try await store.importDocument(.customersOnly)

        #expect(await store.revision == before + 1)
    }

    @Test func everyImportThatSucceedsChangesTheRevisionAlsoOneOfTheSameDocument() async throws {
        let store = try DefinitionStore()
        var revisions = [await store.revision]

        for document in try [.customersOnly, Fixture.small.data, Fixture.small.data] {
            try await store.importDocument(document)
            revisions.append(await store.revision)
        }

        #expect(revisions == [0, 1, 2, 3])
    }

    @Test func aRefusedDocumentLeavesTheRevisionAsItIs() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.small()))
        try await store.importDocument(.customersOnly)
        let before = await store.revision

        await #expect(throws: DocumentFault.self) {
            try await store.importDocument(.newerFormat)
        }

        #expect(await store.revision == before)
    }

    @Test func aSaveThatFailsLeavesTheRevisionAsItIs() async throws {
        let store = try DefinitionStore(storage: RecordingStorage(holding: Sample.small(), refusesToSave: true))
        let before = await store.revision

        await #expect(throws: StorageFailure.self) {
            try await store.importDocument(.customersOnly)
        }

        #expect(await store.revision == before)
        #expect(try await store.definitions == Sample.small())
    }

    @Test func aSnapshotGivesTheDefinitionsWithTheirRevisionInOneRead() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.small()))
        let first = await store.snapshot

        let imported = try await store.importDocument(.customersOnly)
        let second = await store.snapshot

        #expect(try first.definitions == Sample.small())
        #expect(second.definitions == imported)
        #expect(second.revision == first.revision + 1)
        #expect(await store.revision == second.revision)
    }

    @Test func theDefinitionsOfTheStorageAreTheFirstRevisionOfAStore() async throws {
        let empty = try DefinitionStore()
        let filled = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.full()))

        #expect(await empty.revision == 0)
        #expect(await filled.revision == 0)
        #expect(try await filled.definitions == Sample.fullWithDefaultPlanApplied())
    }

    @Test func anImportWithADefaultPlanChangesTheRevisionOnce() async throws {
        let store = try DefinitionStore()

        try await store.importDocument(Fixture.full.data)

        #expect(await store.revision == 1)
        #expect(try await store.snapshot.definitions == Sample.fullWithDefaultPlanApplied())
    }

    @Test func everyPlanThatWasAppliedChangesTheRevisionAlsoOneThatChangesNothing() async throws {
        let store = try storeWithGoldPath()
        var revisions = [await store.revision]

        try await store.applyPlan(.named("plan-gold"))
        revisions.append(await store.revision)
        let applied = await store.definitions
        try await store.applyPlan(named: "Gold path")
        revisions.append(await store.revision)

        #expect(revisions == [0, 1, 2])
        #expect(await store.definitions == applied)
    }

    @Test func aPlanThatDoesNotExistLeavesTheRevisionAsItIs() async throws {
        let store = try storeWithGoldPath()
        try await store.applyPlan(named: "Gold path")
        let before = await store.snapshot

        await #expect(throws: PlanNotFound.self) {
            try await store.applyPlan(.named("plan-gone"))
        }
        await #expect(throws: PlanNotFound.self) {
            try await store.applyPlan(named: "Silver path")
        }

        #expect(await store.revision == before.revision)
        #expect(await store.definitions == before.definitions)
    }

    @Test func aSnapshotAfterAPlanGivesTheDefinitionsWithThePlanAppliedAndTheirRevision() async throws {
        let store = try storeWithGoldPath()
        let first = await store.snapshot

        try await store.applyPlan(named: "Gold path")
        let second = await store.snapshot

        #expect(try first.definitions.services == Planned.services().services)
        #expect(try second.definitions.services == Planned.goldServices())
        #expect(second.revision == first.revision + 1)
    }
}
