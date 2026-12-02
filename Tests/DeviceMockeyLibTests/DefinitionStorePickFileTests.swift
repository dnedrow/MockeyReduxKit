@testable import DeviceMockeyLib
import Foundation
import Testing

/// The picks of a store with file storage: the scenarios of "Picks are remembered from one launch to the
/// next" and "How long a pick lasts" of the specification `service-picks`, and the scenarios of the
/// specification `definition-storage` that are about the two files of file storage when a pick is made.
struct DefinitionStorePickFileTests {
    private let directory: TemporaryDirectory
    private let customers: ServiceID
    private let orders: ServiceID
    private let gold: ScenarioID

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
        customers = try Picking.customers()
        orders = try Picking.orders()
        gold = try Picking.scenario("gold")
    }

    /// Returns a store with file storage for the file of the tests, after it imported the given definitions. Without
    /// definitions, it imported those of the tests of picks, whose default plan puts `Customers` into static
    /// mode with the default scenario `gold` and a delay of 250 ms.
    private func storeAfterAnImport(of definitions: Definitions? = nil) async throws -> DefinitionStore {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Picking.document(definitions ?? Picking.definitions()))
        return store
    }

    /// Returns the current definitions of a store that starts with file storage for the file of the tests, as an
    /// app has them when it starts again.
    private func definitionsAfterARelaunch() async throws -> Definitions {
        try await DefinitionStore(storage: storage).definitions
    }

    /// Returns the names of what the directory of the file holds, in alphabetical order.
    private func namesInTheDirectory() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.url.path).sorted()
    }

    // Picks are remembered from one launch to the next

    @Test func aPickIsThereAgainAfterARelaunchAndEverythingElseIsAsTheImportGaveIt() async throws {
        let store = try await storeAfterAnImport(of: Picking.definitions(defaultPlan: nil))
        let imported = await store.definitions

        try await store.pickDefaultScenario(gold, for: customers)

        let relaunched = try await definitionsAfterARelaunch()
        #expect(try relaunched.services.first == Planned.customers(defaultScenario: "gold"))
        #expect(relaunched.services.dropFirst() == imported.services.dropFirst())
        #expect(relaunched.plans == imported.plans)
        #expect(relaunched.settings == imported.settings)
        #expect(await store.definitions == relaunched)
    }

    @Test func aPickedSettingCountsInThePlaceOfTheOneThatTheDefaultPlanGives() async throws {
        let store = try await storeAfterAnImport()
        #expect(try await store.definitions == Picking.loaded())

        try await store.pickDelay(milliseconds: 500, for: customers)

        let customers = try Planned.customers(mode: .static, delay: 500, defaultScenario: "gold")
        #expect(try await definitionsAfterARelaunch() == Picking.loaded(customers: customers))
    }

    @Test func severalPicksForOneServiceAreAllThereAfterARelaunch() async throws {
        let store = try await storeAfterAnImport(of: Picking.definitions(defaultPlan: nil))

        try await store.pickResponseMode(.static, for: customers)
        try await store.pickDelay(milliseconds: 500, for: customers)

        let relaunched = try await definitionsAfterARelaunch()
        #expect(try relaunched.services.first == Planned.customers(mode: .static, delay: 500))
    }

    @Test func picksForSeveralServicesAreAllThereAfterARelaunch() async throws {
        let store = try await storeAfterAnImport(of: Picking.definitions(defaultPlan: nil))

        try await store.pickDefaultScenario(gold, for: customers)
        try await store.pickDelay(milliseconds: 500, for: orders)

        #expect(try await definitionsAfterARelaunch().services == [
            Planned.customers(defaultScenario: "gold"),
            Planned.orders(delay: 500),
            Planned.billing()
        ])
    }

    @Test func aPickIsStillThereAfterASecondRelaunch() async throws {
        try await storeAfterAnImport().pickDelay(milliseconds: 500, for: customers)
        let first = try await definitionsAfterARelaunch()

        let second = try await definitionsAfterARelaunch()

        #expect(second == first)
        #expect(second.services.first?.delayMillis == 500)
    }

    @Test func aStoreThatStartedWithPicksAddsALaterPickToThem() async throws {
        try await storeAfterAnImport().pickDelay(milliseconds: 500, for: customers)
        let relaunched = try DefinitionStore(storage: storage)

        try await relaunched.pickResponseMode(.dynamic, for: customers)

        let customers = try Planned.customers(mode: .dynamic, delay: 500, defaultScenario: "gold")
        #expect(try await definitionsAfterARelaunch() == Picking.loaded(customers: customers))
    }

    // How long a pick lasts

    @Test func aLaterPickOfTheSameSettingCountsAfterARelaunch() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)

        try await store.pickDelay(milliseconds: 0, for: customers)

        #expect(try await definitionsAfterARelaunch().services.first?.delayMillis == 0)
    }

    @Test func aPickOfAnotherSettingLeavesAnEarlierPickAsItIs() async throws {
        let store = try await storeAfterAnImport(of: Picking.definitions(defaultPlan: nil))
        try await store.pickDefaultScenario(gold, for: customers)

        try await store.pickDelay(milliseconds: 500, for: customers)

        #expect(await store.definitions.services.first?.defaultScenarioID == gold)
        #expect(try await definitionsAfterARelaunch().services.first == Planned.customers(delay: 500, defaultScenario: "gold"))
    }

    @Test func aPickForAnotherServiceLeavesAnEarlierPickAsItIs() async throws {
        let store = try await storeAfterAnImport(of: Picking.definitions(defaultPlan: nil))
        try await store.pickDefaultScenario(gold, for: customers)

        try await store.pickDelay(milliseconds: 500, for: orders)

        #expect(await store.definitions.services.first?.defaultScenarioID == gold)
        #expect(try await definitionsAfterARelaunch().services.first?.defaultScenarioID == gold)
    }

    // The two files of file storage

    @Test func aPickLeavesTheFileOfTheDocumentAsItIsAndPutsTheRecordBesideIt() async throws {
        let store = try await storeAfterAnImport()
        let document = try Data(contentsOf: storage.fileURL)
        #expect(try namesInTheDirectory() == ["definitions.json"])

        try await store.pickDelay(milliseconds: 500, for: customers)

        #expect(try Data(contentsOf: storage.fileURL) == document)
        #expect(try DefinitionsDocument.definitions(from: document) == Picking.definitions())
        #expect(try namesInTheDirectory() == ["definitions.json", "definitions.picks.json"])
        let record = try storage.loadPickRecord()
        #expect(Picking.picks(in: record) == Picking.picks(PickedSettings(delayMillis: 500), for: customers))
    }

    @Test func noRecordExistsBeforeTheFirstPick() async throws {
        let store = try await storeAfterAnImport()

        try await store.applyPlan(named: "Error path")

        #expect(try namesInTheDirectory() == ["definitions.json"])
        #expect(try storage.loadPickRecord() == nil)
    }

    @Test func anAcknowledgedPickIsInTheStorage() async throws {
        let store = try await storeAfterAnImport()

        let picked = try await store.pickDefaultScenario(.named("scn-silver"), for: customers)

        #expect(try await DefinitionStore(storage: storage).definitions.services.first == picked)
        #expect(picked.defaultScenarioID?.rawValue == "scn-silver")
    }

    @Test func aPickThatFailedIsNotRemembered() async throws {
        let store = try await storeAfterAnImport()
        let imported = await store.definitions

        await #expect(throws: ServiceNotFound.self) {
            try await store.pickDelay(milliseconds: 500, for: .named("svc-gone"))
        }
        await #expect(throws: ScenarioNotFound.self) {
            try await store.pickDefaultScenario(.named("scn-gone"), for: customers)
        }

        #expect(try await definitionsAfterARelaunch() == imported)
        #expect(try namesInTheDirectory() == ["definitions.json"])
    }

    @Test func aPickTakesThePlaceOfARecordThatCouldNotBeRead() async throws {
        try await storeAfterAnImport().pickResponseMode(.proxy, for: customers)
        let whole = try Data(contentsOf: storage.pickRecordURL)
        try whole.prefix(whole.count / 2).write(to: storage.pickRecordURL)
        let store = try DefinitionStore(storage: storage)
        #expect(try await store.definitions == Picking.loaded())

        try await store.pickDelay(milliseconds: 500, for: customers)

        let customers = try Planned.customers(mode: .static, delay: 500, defaultScenario: "gold")
        #expect(try await definitionsAfterARelaunch() == Picking.loaded(customers: customers))
        #expect(Picking.picks(in: try storage.loadPickRecord()) == Picking.picks(PickedSettings(delayMillis: 500), for: self.customers))
    }

    @Test func theDefinitionsOfTheStorageAreAsTheyWereImportedAfterAPick() async throws {
        let store = try await storeAfterAnImport()

        try await store.pickDelay(milliseconds: 500, for: customers)
        try await store.pickResponseMode(.proxy, for: orders)

        #expect(try storage.load() == Picking.definitions())
    }

    @Test func aPickReplacesTheFileOfTheRecordAndDoesNotWriteIntoIt() async throws {
        let store = try await storeAfterAnImport()
        try await store.pickDelay(milliseconds: 500, for: customers)
        let earlier = try Data(contentsOf: storage.pickRecordURL)
        let reader = try FileHandle(forReadingFrom: storage.pickRecordURL)
        defer { try? reader.close() }

        try await store.pickResponseMode(.proxy, for: customers)

        let later = try storage.loadPickRecord()
        #expect(try reader.readToEnd() == earlier)
        #expect(Picking.picks(in: earlier) == Picking.picks(PickedSettings(delayMillis: 500), for: customers))
        #expect(Picking.picks(in: later) == Picking.picks(PickedSettings(responseMode: .proxy, delayMillis: 500), for: customers))
        #expect(try namesInTheDirectory() == ["definitions.json", "definitions.picks.json"])
    }
}
