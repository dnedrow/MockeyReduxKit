import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios "Two imports at the same time" and "Reading during a replacement" of the specification
/// `definition-storage`.
struct DefinitionStoreConcurrencyTests {
    /// What the import of each fixture document makes current, for the definitions that the document states
    /// and that the storage is given. The default plan of `full.json` changes its service `Customers`.
    private func currentAfterImport() throws -> [Definitions: Definitions] {
        try [Sample.full(): Sample.fullWithDefaultPlanApplied(), Sample.small(): Sample.small(), .empty: .empty]
    }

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
        #expect(try [Sample.fullWithDefaultPlanApplied(), Sample.small()].contains(current))
        #expect(try [Sample.full(), Sample.small()].contains(storage.held))
        #expect(try currentAfterImport()[storage.held] == current)
        #expect(storage.saves.count == 2)
        #expect(storage.saves.last == storage.held)
    }

    @Test func manyImportsAtTheSameTimeLeaveTheStorageWithTheDocumentOfTheCurrentDefinitions() async throws {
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

        let current = try currentAfterImport()
        #expect(storage.saves.count == 60)
        #expect(Set(storage.saves).isSubset(of: Set(current.keys)))
        #expect(storage.saves.last == storage.held)
        #expect(await store.definitions == current[storage.held])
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

        let complete: Set<Definitions> = try [.empty, Sample.fullWithDefaultPlanApplied(), Sample.small()]
        #expect(seen.isEmpty == false)
        #expect(seen.isSubset(of: complete))
    }
}
