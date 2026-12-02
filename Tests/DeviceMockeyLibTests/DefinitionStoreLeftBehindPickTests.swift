@testable import DeviceMockeyLib
import Foundation
import Testing

/// What an import does with picks that were left behind for its document: the scenarios of "An import drops
/// picks that were left behind for its document" of the specification `service-picks`, and the scenario
/// "Import with a record that cannot be read".
///
/// A record is left behind when an import is cut off after its save, and when an import cannot remove it.
/// The storage then holds the definitions of the later document and the picks of the earlier one, which
/// count for nothing. They must not count again when the earlier document is imported once more.
struct DefinitionStoreLeftBehindPickTests {
    private let customers: ServiceID

    /// The definitions of the earlier document, for which the pick was made. They designate no default plan,
    /// and `Customers` has a delay of 250 ms.
    private let earlier: Definitions

    /// The definitions of the later document, which took the place of the earlier one. `Customers` has a
    /// delay of 100 ms.
    private let later: Definitions

    /// The record of a pick that gave `Customers` a delay of 500 ms, made for `earlier`.
    private let leftBehind: Data

    init() throws {
        customers = try Picking.customers()
        earlier = try Picking.definitions(defaultPlan: nil)
        later = try Definitions(
            services: [Planned.customers(delay: 100), Planned.orders(), Planned.billing()],
            plans: earlier.plans
        )
        leftBehind = try Picking.record(Picking.picks(PickedSettings(delayMillis: 500), for: customers), for: earlier)
    }

    // An import drops picks that were left behind for its document

    @Test func aDocumentThatIsImportedAgainAfterAnImportThatWasCutOffHasNoPicks() async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(earlier))
        try await store.pickDelay(milliseconds: 500, for: customers)
        // The app is ended while the later document is imported, after the storage held its definitions.
        try storage.save(later)
        let relaunched = try DefinitionStore(storage: storage)
        #expect(await relaunched.definitions == later)
        #expect(directory.holds("definitions.picks.json"))

        let imported = try await relaunched.importDocument(Picking.document(earlier))

        #expect(imported == earlier)
        #expect(imported.services.first?.delayMillis == 250)
        #expect(try await DefinitionStore(storage: storage).definitions == earlier)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
    }

    @Test func anAppThatIsEndedWhileTheDocumentIsImportedAgainStartsWithoutThePicksThatWereLeftBehind() async throws {
        let storage = RecordingStorage(holding: later, record: leftBehind)
        let store = try DefinitionStore(storage: storage)
        storage.failAfterSavingDefinitions()

        await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(earlier))
        }

        #expect(storage.held == earlier)
        #expect(storage.record == nil)
        let relaunched = try DefinitionStore(storage: storage)
        #expect(await relaunched.definitions == earlier)
        #expect(await relaunched.definitions.services.first?.delayMillis == 250)
    }

    @Test func anImportFailsWhenThePicksThatWereLeftBehindForItsDocumentCannotBeDroppedAndChangesNothing() async throws {
        let storage = RecordingStorage(holding: later, record: leftBehind, refusesToSaveRecords: true)
        let store = try DefinitionStore(storage: storage)
        let before = await store.snapshot

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(earlier))
        }

        #expect(failure?.message == "The storage refuses to save a record.")
        #expect(await store.definitions == later)
        #expect(await store.definitions.services.first?.delayMillis == 100)
        #expect(await store.revision == before.revision)
        #expect(storage.held == later)
        #expect(storage.saves.isEmpty)
        #expect(storage.record == leftBehind)
        let relaunched = try DefinitionStore(storage: storage)
        #expect(await relaunched.definitions == later)
        #expect(await relaunched.definitions.services.first?.delayMillis == 100)
    }

    @Test func picksThatAnImportCouldNotDropDoNotComeBackWhenTheirDocumentIsImportedAgain() async throws {
        let storage = RecordingStorage()
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(earlier))
        try await store.pickDelay(milliseconds: 500, for: customers)
        storage.stopSavingRecords()
        // The record cannot be removed. It was made for other definitions than the imported ones, so the
        // import succeeds, and the record stays behind.
        try await store.importDocument(Picking.document(later))
        #expect(Picking.picks(in: storage.record) != nil)

        await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(earlier))
        }

        #expect(await store.definitions == later)
        #expect(storage.held == later)
        #expect(storage.saves == [earlier, later])
        #expect(try await DefinitionStore(storage: storage).definitions == later)
    }

    @Test func aRecordFileThatCannotBeRemovedFailsTheImportOfTheDocumentThatItWasMadeFor() async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(earlier))
        try await store.pickDelay(milliseconds: 500, for: customers)
        let record = storage.pickRecordURL.path
        try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: record)
        defer {
            try? FileManager.default.setAttributes([.immutable: false], ofItemAtPath: record)
        }
        try await store.importDocument(Picking.document(later))
        #expect(directory.holds("definitions.picks.json"))

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(earlier))
        }

        #expect(failure?.file?.path == record)
        #expect(await store.definitions == later)
        #expect(try storage.load() == later)
        #expect(try await DefinitionStore(storage: storage).definitions == later)
    }

    // The step before the save

    @Test func anImportThatCannotBeSavedHasDroppedThePicksThatWereLeftBehindForItsDocumentAndNothingElse() async throws {
        let storage = RecordingStorage(holding: later, record: leftBehind, refusesToSave: true)
        let store = try DefinitionStore(storage: storage)
        let before = await store.snapshot

        let failure = await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(earlier))
        }

        #expect(failure?.message == "The storage refuses to save.")
        #expect(storage.recordSaves == [nil])
        #expect(storage.record == nil)
        #expect(storage.held == later)
        #expect(await store.definitions == later)
        #expect(await store.revision == before.revision)
        #expect(try await DefinitionStore(storage: storage).definitions == later)
    }

    @Test func anImportThatCannotBeSavedLeavesARecordThatWasMadeForOtherDefinitionsAsItIs() async throws {
        let storage = RecordingStorage(holding: later, record: leftBehind, refusesToSave: true)
        let store = try DefinitionStore(storage: storage)
        let third = try Definitions(
            services: [Planned.customers(delay: 70), Planned.orders(), Planned.billing()],
            plans: earlier.plans
        )

        await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(third))
        }

        #expect(storage.record == leftBehind)
        #expect(storage.recordSaves.isEmpty)
    }

    @Test func theRecordOfTheStoreIsRemovedAfterTheSaveAndNotBeforeIt() async throws {
        let storage = RecordingStorage(holding: earlier)
        let store = try DefinitionStore(storage: storage)
        try await store.pickDelay(milliseconds: 500, for: customers)
        let record = storage.record
        storage.stopSavingDefinitions()

        await #expect(throws: StorageFailure.self) {
            try await store.importDocument(Picking.document(earlier))
        }

        #expect(storage.record == record)
        #expect(storage.recordSaves.count == 1)
        #expect(await store.definitions.services.first?.delayMillis == 500)
    }

    // A record that cannot be read

    @Test func aRecordThatCannotBeReadDoesNotKeepADocumentFromBeingImported() async throws {
        let directory = try TemporaryDirectory()
        let storage = FileDefinitionStorage(fileURL: directory.file())
        let document = try Picking.definitions()
        let whole = try Picking.record(Picking.picks(PickedSettings(delayMillis: 500), for: customers), for: document)
        try storage.save(later)
        try whole.prefix(whole.count / 2).write(to: storage.pickRecordURL)
        let store = try DefinitionStore(storage: storage)
        #expect(await store.definitions == later)
        let loaded = try Picking.loaded()

        let imported = try await store.importDocument(Picking.document(document))

        #expect(imported == loaded)
        #expect(await store.definitions == loaded)
        #expect(try await DefinitionStore(storage: storage).definitions == loaded)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
    }

    @Test(arguments: [false, true])
    func anImportStillWorksWhenTheStorageCannotGiveItsRecord(alsoCannotRemoveIt: Bool) async throws {
        let storage = RecordingStorage(
            holding: later,
            record: leftBehind,
            refusesToSaveRecords: alsoCannotRemoveIt,
            failsToLoadRecord: true
        )
        let store = try DefinitionStore(storage: storage)

        let imported = try await store.importDocument(Picking.document(earlier))

        #expect(imported == earlier)
        #expect(await store.definitions == earlier)
        #expect(storage.held == earlier)
        // A record that the storage can neither give nor remove stays. The store cannot tell what it holds.
        #expect(storage.record == (alsoCannotRemoveIt ? leftBehind : nil))
    }
}
