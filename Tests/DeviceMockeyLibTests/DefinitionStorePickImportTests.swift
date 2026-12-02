@testable import DeviceMockeyLib
import Foundation
import Testing

/// What an import does to the picks: the scenarios of "An import drops the picks" of the specification
/// `service-picks`, and the scenarios of `definition-storage` that are about an import after a pick. An
/// import commits with the save of its document, also when the record of picks cannot be removed.
struct DefinitionStorePickImportTests {
    private let directory: TemporaryDirectory
    private let customers: ServiceID

    /// The definitions of the document that the tests import first. They designate no default plan, and
    /// `Customers` is in proxy mode with the default scenario `silver` and a delay of 250 ms.
    private let stated: Definitions

    /// The definitions of another document with the same services, in which `Customers` has a delay of
    /// 100 ms. A pick that was made for `stated` names a service of these definitions as well.
    private let other: Definitions

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
        customers = try Picking.customers()
        stated = try Picking.definitions(defaultPlan: nil)
        other = try Definitions(
            services: [Planned.customers(delay: 100), Planned.orders(), Planned.billing()],
            plans: stated.plans
        )
    }

    /// Returns a store with file storage for the file of the tests, after it imported `stated`.
    private func storeAfterAnImport() async throws -> DefinitionStore {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(stated))
        return store
    }

    /// Returns the current definitions of a store that starts with file storage for the file of the tests, as an
    /// app has them when it starts again.
    private func definitionsAfterARelaunch() async throws -> Definitions {
        try await DefinitionStore(storage: storage).definitions
    }

    // An import drops the picks

    @Test func anImportAfterPicksGivesTheDefinitionsOfItsDocumentAlsoAfterARelaunch() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDefaultScenario(Picking.scenario("gold"), for: customers)
        try await store.pickDelay(milliseconds: 500, for: customers)

        let imported = try await store.importDocument(Picking.document(other))

        #expect(imported == other)
        #expect(imported.services.first?.defaultScenarioID?.rawValue == "scn-silver")
        #expect(imported.services.first?.delayMillis == 100)
        #expect(await store.definitions == other)
        #expect(try await definitionsAfterARelaunch() == other)
    }

    @Test func theSameDocumentImportedAgainDropsThePicksAsWell() async throws {
        let store = try DefinitionStore(storage: storage)
        let first = try await store.importDocument(Picking.document(stated))
        try await store.pickDelay(milliseconds: 500, for: customers)
        #expect(await store.definitions != first)

        let second = try await store.importDocument(Picking.document(stated))

        #expect(second == first)
        #expect(await store.definitions == first)
        #expect(try await definitionsAfterARelaunch() == first)
    }

    @Test func aRefusedDocumentLeavesThePicksAsTheyWereAlsoAfterARelaunch() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)
        let picked = await store.definitions
        let files = try [Data(contentsOf: storage.fileURL), Data(contentsOf: storage.pickRecordURL)]

        await #expect(throws: DocumentFault.self) {
            try await store.importDocument(.newerFormat)
        }

        #expect(await store.definitions == picked)
        #expect(picked.services.first?.delayMillis == 500)
        #expect(try await definitionsAfterARelaunch() == picked)
        #expect(try [Data(contentsOf: storage.fileURL), Data(contentsOf: storage.pickRecordURL)] == files)
    }

    @Test func anImportThatCannotBeSavedLeavesThePicksAsTheyWere() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        let before = await store.snapshot
        let record = storage.record
        storage.stopSavingDefinitions()

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(other))
        }

        #expect(failure?.message == "The storage refuses to save.")
        #expect(await store.definitions == before.definitions)
        #expect(await store.definitions.services.first?.delayMillis == 500)
        #expect(await store.revision == before.revision)
        #expect(storage.record == record)
        #expect(storage.recordSaves.count == 1)
        #expect(try await DefinitionStore(storage: storage).definitions == before.definitions)
    }

    @Test func anImportAfterAPickGivesTheSettingOfItsDocument() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(stated))
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.importDocument(Picking.document(other))

        #expect(await store.definitions.services.first?.delayMillis == 100)
    }

    @Test func anImportIntoAStoreThatStartedWithPicksDropsThem() async throws {
        try await storeAfterAnImport().pickDelay(milliseconds: 500, for: customers)
        let relaunched = try DefinitionStore(storage: storage)
        #expect(await relaunched.definitions.services.first?.delayMillis == 500)

        try await relaunched.importDocument(Picking.document(stated))

        #expect(await relaunched.definitions == stated)
        #expect(try await definitionsAfterARelaunch() == stated)
    }

    @Test func thePicksAreGoneForTheStoreItselfAfterAnImport() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(stated))
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.applyPlan(named: "Gold path")
        try await store.importDocument(Picking.document(other))

        let reset = try await store.resetPicks()

        #expect(reset == other)
    }

    @Test func aPickAfterAnImportIsRememberedForTheDocumentOfThatImport() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.importDocument(Picking.document(other))

        try await store.pickResponseMode(.static, for: customers)

        #expect(try await definitionsAfterARelaunch().services.first == Planned.customers(mode: .static, delay: 100))
        #expect(try storage.load() == other)
    }

    // The record and the storage

    @Test func anImportRemovesTheFileOfTheRecord() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)
        #expect(directory.holds("definitions.picks.json"))

        try await store.importDocument(Picking.document(other))

        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
    }

    @Test func customStorageIsToldToKeepNoRecordWhenADocumentIsImported() async throws {
        let storage = RecordingStorage(holding: stated)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.importDocument(Picking.document(other))

        #expect(storage.saves == [other])
        #expect(storage.recordSaves.count == 2)
        #expect(storage.recordSaves.last == .some(nil))
        #expect(storage.record == nil)
    }

    // Storage that cannot remove the record

    @Test func anImportOfTheSameDocumentFailsWhenThePicksCannotBeDroppedAndChangesNothing() async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(stated))
        try await store.pickDelay(milliseconds: 500, for: customers)
        let before = await store.snapshot
        let record = storage.record
        storage.stopSavingRecords()

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(stated))
        }

        #expect(failure?.message == "The storage refuses to save a record.")
        #expect(await store.definitions == before.definitions)
        #expect(await store.definitions.services.first?.delayMillis == 500)
        #expect(await store.revision == before.revision)
        #expect(storage.held == stated)
        #expect(storage.record == record)
        #expect(try await DefinitionStore(storage: storage).definitions == before.definitions)
    }

    @Test func anImportOfAnotherDocumentSucceedsWhenTheRecordCannotBeRemovedAndNoPickCountsAfterIt() async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(stated))
        try await store.pickDelay(milliseconds: 500, for: customers)
        let record = storage.record
        storage.stopSavingRecords()

        let imported = try await store.importDocument(Picking.document(other))

        #expect(imported == other)
        #expect(await store.definitions == other)
        #expect(storage.held == other)
        #expect(storage.record == record)
        #expect(record != nil)
        #expect(try await DefinitionStore(storage: storage).definitions == other)
    }
}
