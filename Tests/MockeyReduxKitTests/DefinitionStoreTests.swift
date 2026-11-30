import Foundation
import MockeyReduxKit
import Testing

/// The scenarios of the specification `definition-storage` that need no file.
struct DefinitionStoreTests {
    @Test func aStoreWithoutAStorageStartsWithoutDefinitions() async throws {
        let store = try DefinitionStore()

        #expect(await store.definitions == Definitions.empty)
    }

    @Test func anImportIntoEmptyDefinitionsGivesTheDefinitionsOfTheDocument() async throws {
        let stated = try Sample.full(designating: nil)
        let store = try DefinitionStore()

        let imported = try await store.importDocument(DefinitionsDocument.data(for: stated))

        #expect(imported == stated)
        #expect(await store.definitions == stated)
        #expect(imported.services.map(\.id.rawValue) == ["svc-customers", "svc-orders"])
        #expect(imported.plans.map(\.id.rawValue) == ["plan-gold"])
        #expect(imported.twists.map(\.id.rawValue) == ["twist-qa2"])
    }

    @Test func anImportOfADocumentWithADefaultPlanGivesItsDefinitionsWithThatPlanApplied() async throws {
        let stated = try DefinitionsDocument.definitions(from: Fixture.full.data)
        #expect(stated.services.first?.responseMode == .dynamic)
        let store = try DefinitionStore()

        let imported = try await store.importDocument(Fixture.full.data)

        #expect(imported.services.first?.name == "Customers")
        #expect(imported.services.first?.responseMode == .static)
        #expect(try imported == Sample.fullWithDefaultPlanApplied())
        #expect(await store.definitions == imported)
        #expect(imported.services.map(\.id) == stated.services.map(\.id))
        #expect(imported.services.first?.scenarios == stated.services.first?.scenarios)
        #expect(imported.services.last == stated.services.last)
        #expect(imported.plans == stated.plans)
        #expect(imported.twists == stated.twists)
        #expect(imported.settings == stated.settings)
    }

    @Test func anImportOverExistingDefinitionsLeavesNothingOfThem() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.small()))

        try await store.importDocument(.customersOnly)

        let customers = try Service(id: .named("svc-customers"), name: "Customers", mockURL: "customer/{id}")
        let current = await store.definitions
        #expect(current == Definitions(services: [customers]))
        #expect(current.plans.isEmpty)
        #expect(current.settings == Settings())
    }

    @Test func theSameDocumentImportedTwiceGivesTheSameDefinitions() async throws {
        let store = try DefinitionStore()
        let first = try await store.importDocument(Fixture.full.data)

        let second = try await store.importDocument(Fixture.full.data)

        #expect(second == first)
        #expect(second.services.map(\.id) == first.services.map(\.id))
        #expect(await store.definitions == first)
    }

    @Test func aStoreWithoutAStorageKeepsTheDefinitionsOfAnImportToItself() async throws {
        let store = try DefinitionStore()

        try await store.importDocument(Fixture.small.data)

        #expect(try await store.definitions == Sample.small())
        #expect(try await DefinitionStore().definitions == Definitions.empty)
    }

    @Test func aStorageOfTheCallerGivesTheDefinitionsAtStartupAndIsGivenTheOnesOfAnImport() async throws {
        let storage = try RecordingStorage(holding: Sample.small())
        let store = try DefinitionStore(storage: storage)
        #expect(await store.definitions.services.map(\.name) == ["Orders"])

        try await store.importDocument(.customersOnly)

        #expect(storage.saves.map { $0.services.map(\.name) } == [["Customers"]])
        #expect(try storage.saves == [DefinitionsDocument.definitions(from: .customersOnly)])
        #expect(await store.definitions.services.map(\.name) == ["Customers"])
    }

    @Test func aStorageOfTheCallerIsGivenTheDefinitionsOfTheDocumentAndNotWhatItsDefaultPlanChanged() async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)

        try await store.importDocument(Fixture.full.data)

        #expect(try storage.saves == [Sample.full()])
        #expect(try await store.definitions == Sample.fullWithDefaultPlanApplied())
    }

    @Test func aValueThatWasReadStaysAsItIs() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.small()))
        let read = await store.definitions

        try await store.importDocument(.customersOnly)

        #expect(try read == Sample.small())
        #expect(read.services.map(\.name) == ["Orders"])
        #expect(await store.definitions.services.map(\.name) == ["Customers"])
    }

    @Test func aRefusedDocumentLeavesTheDefinitionsAndTheStorageAsTheyWere() async throws {
        let storage = try RecordingStorage(holding: Sample.small())
        let store = try DefinitionStore(storage: storage)

        let fault = await #expect(throws: DocumentFault.self) {
            try await store.importDocument(.newerFormat)
        }

        #expect(fault == .unsupportedFormatVersion(found: 2, supported: 1...1))
        #expect(try await store.definitions == Sample.small())
        #expect(storage.saves.isEmpty)
    }

    @Test func aSaveThatFailsLeavesTheDefinitionsAsTheyWere() async throws {
        let storage = try RecordingStorage(holding: Sample.small(), refusesToSave: true)
        let store = try DefinitionStore(storage: storage)

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.importDocument(.customersOnly)
        }

        #expect(failure?.message == "The storage refuses to save.")
        #expect(try await store.definitions == Sample.small())
        #expect(await store.definitions.services.map(\.name) == ["Orders"])
    }

    @Test func aStoreIsNotCreatedOnAStorageThatCannotGiveItsDefinitions() {
        let failure = #expect(throws: StorageFailure.self) {
            try DefinitionStore(storage: UnreadableStorage())
        }

        #expect(failure?.message == "The storage cannot be read.")
    }
}
