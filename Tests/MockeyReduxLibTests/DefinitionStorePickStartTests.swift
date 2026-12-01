import Foundation
@testable import MockeyReduxLib
import Testing

/// The scenarios in which a store starts with a record of picks: the picks count after the default plan when
/// they were made for the definitions that the storage holds, and a record that does not fit or cannot be
/// read never keeps a store from starting. A start writes nothing.
struct DefinitionStorePickStartTests {
    private let directory: TemporaryDirectory

    /// The definitions that the storage of the tests holds: `Gold path`, which is the default plan, puts
    /// `Customers` into static mode with the default scenario `gold` and a delay of 250 ms.
    private let stated: Definitions

    /// A pick that gave `Customers` a delay of 500 ms.
    private let delayOfCustomers: Picks

    /// What a start with `stated` and `delayOfCustomers` makes current.
    private let loadedWithThePick: Definitions

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
        stated = try Picking.definitions()
        delayOfCustomers = try Picking.picks(PickedSettings(delayMillis: 500), for: Picking.customers())
        loadedWithThePick = try Picking.loaded(
            customers: Planned.customers(mode: .static, delay: 500, defaultScenario: "gold")
        )
    }

    /// Returns the bytes of the file of the document and of the file of the record.
    private func files() throws -> [Data] {
        try [Data(contentsOf: storage.fileURL), Data(contentsOf: storage.pickRecordURL)]
    }

    @Test func aStartAppliesTheDefaultPlanFirstAndThePicksAfterIt() async throws {
        try storage.save(stated)
        try storage.savePickRecord(Picking.record(delayOfCustomers, for: stated))
        let before = try files()

        let store = try DefinitionStore(storage: storage)

        #expect(await store.definitions == loadedWithThePick)
        #expect(await store.revision == 0)
        #expect(try files() == before)
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.url.path).sorted()
        #expect(names == ["definitions.json", "definitions.picks.json"])
    }

    @Test func aStorageOfTheCallerThatHoldsARecordGivesItsPicksAtTheStartAndIsGivenNothing() async throws {
        let storage = try RecordingStorage(holding: stated, record: Picking.record(delayOfCustomers, for: stated))

        let store = try DefinitionStore(storage: storage)

        #expect(await store.definitions == loadedWithThePick)
        #expect(storage.saves.isEmpty)
        #expect(storage.recordSaves.isEmpty)
    }

    @Test func definitionsWithoutADefaultPlanStartAsTheStorageHoldsThemButForTheirPicks() async throws {
        let dynamic = try Planned.customers(mode: .dynamic, delay: 100)
        let held = try Definitions(services: [dynamic, Planned.orders(), Planned.billing()], plans: [Picking.goldPath()])
        let storage = try RecordingStorage(holding: held, record: Picking.record(delayOfCustomers, for: held))

        let store = try DefinitionStore(storage: storage)

        let current = await store.definitions
        #expect(try current.services == [Planned.customers(mode: .dynamic, delay: 500), Planned.orders(), Planned.billing()])
        #expect(current.plans == held.plans)
        #expect(current.settings == held.settings)
    }

    @Test func picksOfSeveralSettingsAndSeveralServicesAllCountAtAStart() async throws {
        var picks = delayOfCustomers
        let silverInDynamicMode = try PickedSettings(defaultScenarioID: Picking.scenario("silver"), responseMode: .dynamic)
        try picks.add(silverInDynamicMode, for: Picking.customers())
        try picks.add(PickedSettings(defaultScenarioID: Picking.scenario("failed")), for: Picking.orders())
        let storage = try RecordingStorage(holding: stated, record: Picking.record(picks, for: stated))

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions.services == [
            Planned.customers(mode: .dynamic, delay: 500, defaultScenario: "silver"),
            Planned.orders(defaultScenario: "failed"),
            Planned.billing()
        ])
    }

    @Test func picksThatWereMadeForOtherDefinitionsDoNotCountWhenTheStoredDocumentWasReplaced() async throws {
        try storage.save(stated)
        try storage.savePickRecord(Picking.record(delayOfCustomers, for: stated))
        let replaced = try Picking.definitions(defaultPlan: nil)
        try Picking.document(replaced).write(to: storage.fileURL)
        let record = try Data(contentsOf: storage.pickRecordURL)

        let store = try DefinitionStore(storage: storage)

        #expect(await store.definitions == replaced)
        #expect(await store.definitions.services.first?.delayMillis == 250)
        #expect(try Data(contentsOf: storage.pickRecordURL) == record)
    }

    @Test func anAppThatWasEndedDuringAnImportStartsWithTheDefinitionsOfThatDocumentAndWithoutPicks() async throws {
        try storage.save(stated)
        try storage.savePickRecord(Picking.record(delayOfCustomers, for: stated))
        let imported = try Definitions(
            services: [Planned.customers(delay: 100), Planned.orders(), Planned.billing()],
            plans: stated.plans,
            settings: stated.settings
        )
        try storage.save(imported)

        let store = try DefinitionStore(storage: storage)

        #expect(await store.definitions == imported.applyingDefaultPlan().definitions)
        #expect(await store.definitions.services.first?.delayMillis == 250)
        #expect(imported != stated)
    }

    @Test func aDamagedRecordDoesNotKeepAStoreFromStartingAndStaysAsItIs() async throws {
        try storage.save(stated)
        let whole = try Picking.record(delayOfCustomers, for: stated)
        try whole.prefix(whole.count / 2).write(to: storage.pickRecordURL)
        let before = try files()

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions == Picking.loaded())
        #expect(try files() == before)
    }

    @Test func aRecordOfANewerVersionDoesNotKeepAStoreFromStartingAndStaysAsItIs() async throws {
        try storage.save(stated)
        let current = try #require(String(bytes: Picking.record(delayOfCustomers, for: stated), encoding: .utf8))
        let newer = current.replacingOccurrences(of: #""formatVersion" : 1"#, with: #""formatVersion" : 2"#)
        #expect(newer != current)
        try Data(newer.utf8).write(to: storage.pickRecordURL)
        let before = try files()

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions == Picking.loaded())
        #expect(try files() == before)
    }

    @Test func aRecordFileThatCannotBeReadDoesNotKeepAStoreFromStarting() async throws {
        try storage.save(stated)
        try FileManager.default.createDirectory(at: storage.pickRecordURL, withIntermediateDirectories: true)
        #expect(throws: StorageFailure.self) {
            try storage.loadPickRecord()
        }

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions == Picking.loaded())
    }

    @Test func aStorageThatFailsToLoadItsRecordGivesAStoreWithoutPicks() async throws {
        let record = try Picking.record(delayOfCustomers, for: stated)
        let storage = RecordingStorage(holding: stated, record: record, failsToLoadRecord: true)

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions == Picking.loaded())
        #expect(storage.record == record)
        #expect(storage.recordSaves.isEmpty)
    }

    @Test func aRecordWithoutPicksGivesAStartWithoutPicks() async throws {
        let storage = try RecordingStorage(holding: stated, record: Picking.record(Picks(), for: stated))

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions == Picking.loaded())
    }

    @Test func aStoreWithoutARecordStartsAsItDidBefore() async throws {
        try storage.save(stated)

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions == Picking.loaded())
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
    }
}
