import Foundation
import MockeyReduxKit
import Testing

/// The scenarios "Two imports at the same time" and "Reading during a replacement" of the specification
/// `definition-storage`.
struct DefinitionStoreConcurrencyTests {
    @Test(arguments: 0..<25)
    func twoImportsAtTheSameTimeLeaveTheStoreAndTheStorageWithTheDefinitionsOfOneDocument(round: Int) async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)
        let documents = try [Fixture.full.data, Fixture.small.data]

        try await withThrowingTaskGroup(of: Void.self) { group in
            for document in documents {
                group.addTask {
                    _ = try await store.importDocument(document)
                }
            }
            try await group.waitForAll()
        }

        let current = await store.definitions
        #expect(try [Sample.full(), Sample.small()].contains(current))
        #expect(storage.held == current)
        #expect(storage.saves.count == 2)
        #expect(storage.saves.last == current)
    }

    @Test func manyImportsAtTheSameTimeLeaveTheStorageWithTheDefinitionsOfTheStore() async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)
        let documents = try [Fixture.full.data, Fixture.small.data, Fixture.empty.data]

        try await withThrowingTaskGroup(of: Void.self) { group in
            for round in 0..<60 {
                group.addTask {
                    _ = try await store.importDocument(documents[round % documents.count])
                }
            }
            try await group.waitForAll()
        }

        let complete: Set<Definitions> = try [Sample.full(), Sample.small(), .empty]
        #expect(storage.saves.count == 60)
        #expect(Set(storage.saves).isSubset(of: complete))
        #expect(await store.definitions == storage.held)
        #expect(await store.definitions == storage.saves.last)
    }

    @Test func everyReadDuringImportsGivesCompleteDefinitions() async throws {
        let store = try DefinitionStore()
        let documents = try [Fixture.full.data, Fixture.small.data]

        let seen = try await withThrowingTaskGroup(of: Set<Definitions>.self) { group in
            group.addTask {
                for round in 0..<100 {
                    _ = try await store.importDocument(documents[round % documents.count])
                }
                return []
            }
            for _ in 0..<4 {
                group.addTask {
                    var seen = Set<Definitions>()
                    for _ in 0..<500 {
                        seen.insert(await store.definitions)
                    }
                    return seen
                }
            }
            return try await group.reduce(into: Set<Definitions>()) { $0.formUnion($1) }
        }

        let complete: Set<Definitions> = try [.empty, Sample.full(), Sample.small()]
        #expect(seen.isEmpty == false)
        #expect(seen.isSubset(of: complete))
    }
}
