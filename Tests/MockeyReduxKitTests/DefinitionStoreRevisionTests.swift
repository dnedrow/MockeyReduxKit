import Foundation
@testable import MockeyReduxKit
import Testing

/// The revision of a definition store, which counts the imports that took effect. An engine compiles the
/// definitions of a store once for each revision.
struct DefinitionStoreRevisionTests {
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

    @Test func theDefinitionsOfAStorageAreTheFirstRevisionOfAStore() async throws {
        let empty = try DefinitionStore()
        let filled = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.full()))

        #expect(await empty.revision == 0)
        #expect(await filled.revision == 0)
    }
}
