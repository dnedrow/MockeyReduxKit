import DeviceMockeyLib
import Foundation
import Testing

/// The default plan at the loads of a store: at startup, and after an import. The cases of the startup follow
/// `EngineLoadingTest` of Mockey Redux.
struct DefinitionStoreDefaultPlanTests {
    private let directory: TemporaryDirectory

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
    }

    /// Returns a definitions document with the service `Customers` in dynamic mode and the plan `Gold path`
    /// with the given items. Its settings designate the plan with the given identifier as the default plan,
    /// or no plan.
    private func document(items: [String], defaultPlan: String?) -> Data {
        let settings = defaultPlan.map { #", "settings": {"defaultPlanId": "\#($0)"}"# } ?? ""
        let service = #""id": "svc-customers", "name": "Customers", "mockUrl": "customer/{id}""#
        let customers = #"{\#(service), "responseMode": "dynamic"}"#
        let plan = #"{"id": "plan-gold", "name": "Gold path", "items": [\#(items.joined(separator: ", "))]}"#
        return Data(#"{"services": [\#(customers)], "plans": [\#(plan)]\#(settings)}"#.utf8)
    }

    /// The item of a plan that puts `Customers` into static mode with a delay of 250 ms.
    private let staticCustomers = #"{"serviceName": "Customers", "responseMode": "static", "delayMillis": 250}"#

    /// The item of a plan for the service `Shipping`, which the documents of the tests do not hold.
    private let shipping = #"{"serviceName": "Shipping", "scenarioName": "ok", "responseMode": "static"}"#

    // At startup

    @Test func theDefaultPlanIsAppliedAfterTheDefinitionsWereLoaded() async throws {
        try Fixture.full.data.write(to: directory.file())
        #expect(try storage.load().services.first?.responseMode == .dynamic)

        let store = try DefinitionStore(storage: storage)

        #expect(try await store.definitions == Sample.fullWithDefaultPlanApplied())
        #expect(await store.definitions.services.first?.responseMode == .static)
        #expect(try Data(contentsOf: directory.file()) == Fixture.full.data)
    }

    @Test func aStoreStartsWithTheDefaultPlanOfItsStorageAppliedAndSavesNothing() async throws {
        let storage = try RecordingStorage(holding: Sample.full())
        #expect(storage.held.services.first?.responseMode == .dynamic)

        let store = try DefinitionStore(storage: storage)

        let customers = try #require(await store.definitions.services.first)
        #expect(customers.name == "Customers")
        #expect(customers.responseMode == .static)
        #expect(customers.delayMillis == 250)
        #expect(storage.saves.isEmpty)
        #expect(try storage.held == Sample.full())
    }

    @Test func definitionsWithoutADefaultPlanAreAsTheyWereLoaded() async throws {
        let withoutDefault = try Sample.full(designating: nil)
        let storage = RecordingStorage(holding: withoutDefault)

        let store = try DefinitionStore(storage: storage)

        #expect(await store.definitions == withoutDefault)
        #expect(await store.definitions.services.first?.responseMode == .dynamic)
        #expect(storage.saves.isEmpty)
    }

    @Test func definitionsThatDesignateAPlanThatTheyDoNotHoldAreAsTheyWereLoaded() async throws {
        let dangling = try Sample.full(designating: .named("plan-gone"))

        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(dangling))

        #expect(await store.definitions == dangling)
        #expect(await store.definitions.settings.defaultPlanID?.rawValue == "plan-gone")
    }

    // After an import

    @Test func theDefaultPlanIsAppliedAfterAnImportAndTheImportGivesTheDefinitionsWithIt() async throws {
        let stated = try #require(try DefinitionsDocument.definitions(from: Fixture.full.data).services.first)
        #expect(stated.responseMode == .dynamic)
        #expect(stated.delayMillis == 100)
        let store = try DefinitionStore()

        let imported = try await store.importDocument(Fixture.full.data)

        let customers = try #require(await store.definitions.services.first)
        #expect(customers.name == "Customers")
        #expect(customers.responseMode == .static)
        #expect(customers.delayMillis == 250)
        #expect(await store.definitions == imported)
        #expect(try imported == Sample.fullWithDefaultPlanApplied())
    }

    @Test func anImportOfADocumentWithoutADefaultPlanLeavesEveryServiceAsTheDocumentStatesIt() async throws {
        let document = document(items: [staticCustomers], defaultPlan: nil)
        let stated = try DefinitionsDocument.definitions(from: document)
        #expect(stated.plans.map(\.name) == ["Gold path"])
        #expect(stated.settings.defaultPlanID == nil)
        let store = try DefinitionStore()

        let imported = try await store.importDocument(document)

        #expect(imported == stated)
        #expect(await store.definitions.services == stated.services)
        #expect(await store.definitions.services.map(\.responseMode) == [.dynamic])
    }

    @Test func anImportOfADocumentThatDesignatesAPlanThatItDoesNotHoldSucceedsAndAppliesNothing() async throws {
        let document = document(items: [staticCustomers], defaultPlan: "plan-gone")
        let stated = try DefinitionsDocument.definitions(from: document)
        let store = try DefinitionStore()

        let imported = try await store.importDocument(document)

        #expect(imported == stated)
        #expect(await store.definitions.services == stated.services)
        #expect(await store.definitions.services.map(\.responseMode) == [.dynamic])
        #expect(await store.definitions.settings.defaultPlanID?.rawValue == "plan-gone")
    }

    @Test func anImportSucceedsWithADefaultPlanThatHasAnItemThatCannotBeApplied() async throws {
        let document = document(items: [shipping, staticCustomers], defaultPlan: "plan-gold")
        let stated = try DefinitionsDocument.definitions(from: document)
        #expect(stated.services.map(\.name) == ["Customers"])
        #expect(stated.plans.first?.items.map(\.serviceName) == ["Shipping", "Customers"])
        let store = try DefinitionStore()

        let imported = try await store.importDocument(document)

        let customers = try #require(imported.services.first)
        #expect(customers.responseMode == .static)
        #expect(customers.delayMillis == 250)
        #expect(imported.services.count == 1)
        #expect(await store.definitions == imported)
    }

    @Test func afterAnImportTheFileHoldsTheDocumentAndTheCurrentDefinitionsHaveItsDefaultPlanApplied() async throws {
        let store = try DefinitionStore(storage: storage)

        try await store.importDocument(Fixture.full.data)

        #expect(try storage.load().services.first?.responseMode == .dynamic)
        #expect(try storage.load() == Sample.full())
        #expect(await store.definitions.services.first?.responseMode == .static)
        #expect(try await store.definitions == Sample.fullWithDefaultPlanApplied())
    }
}
