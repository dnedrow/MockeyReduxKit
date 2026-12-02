#if os(iOS)
@testable import DeviceMockey
import DeviceMockeyLib
import Foundation
import os
import Testing

extension Identifier {
    /// Returns the identifier with the given text, which a test knows not to be blank.
    static func named(_ text: String) throws -> Identifier {
        try #require(Identifier(rawValue: text))
    }
}

/// Definitions for the tests of the screens, with the names that the specifications of the screens use:
/// the services `Customers`, `Orders`, and `Billing`, and the plans `Gold path` and `Error path`.
enum Sample {
    /// The real URL of the service `Customers`.
    static let customersURL = "http://qa1.example.com/customers/{id}"

    /// Returns the identifier of the service `Customers`.
    static func customersID() throws -> ServiceID {
        try .named("svc-customers")
    }

    /// Returns the identifier of the service `Orders`.
    static func ordersID() throws -> ServiceID {
        try .named("svc-orders")
    }

    /// Returns the identifier of the scenario with the given name.
    static func scenarioID(_ name: String) throws -> ScenarioID {
        try .named("scn-\(name)")
    }

    /// Returns the identifier of the plan `Gold path`.
    static func goldPathID() throws -> PlanID {
        try .named("plan-gold")
    }

    /// Returns the identifier of the plan `Error path`.
    static func errorPathID() throws -> PlanID {
        try .named("plan-error")
    }

    /// Returns a scenario whose identifier is `scn-` followed by its name, unless another one is given.
    static func scenario(
        _ name: String,
        id: String? = nil,
        status: Int = 200,
        criterion: MatchCriterion = .none,
        method: String? = nil,
        delay: Int = 0
    ) throws -> Scenario {
        try Scenario(
            id: .named(id ?? "scn-\(name)"),
            name: name,
            statusCode: status,
            matchCriterion: criterion,
            methodRestriction: method,
            delayMillis: delay
        )
    }

    /// Returns the service `Customers` with the mock URL pattern `customer/{id}`, one real URL, the tag `crm`,
    /// and the scenarios `silver` and `gold` in that order: in proxy mode with the default scenario `silver`
    /// and a delay of 250 ms, unless other settings are given.
    ///
    /// - Parameter defaultScenario: The name of the scenario that the service designates as its default
    ///   scenario, or `nil` for a service that designates none.
    static func customers(
        mode: ResponseMode = .proxy,
        delay: Int = 250,
        defaultScenario: String? = "silver",
        scenarios: [Scenario]? = nil,
        errorScenarioID: ScenarioID? = nil
    ) throws -> Service {
        try Service(
            id: customersID(),
            name: "Customers",
            mockURL: "customer/{id}",
            realURLs: [customersURL],
            responseMode: mode,
            delayMillis: delay,
            tags: Tags(["crm"]),
            scenarios: scenarios ?? [scenario("silver"), scenario("gold")],
            defaultScenarioID: defaultScenario.map { try scenarioID($0) },
            errorScenarioID: errorScenarioID
        )
    }

    /// Returns the service `Orders` with the mock URL pattern `http://api.example.com/orders`, which has no
    /// scenario, no real URL, and no tag: in static mode without a delay, unless other settings are given.
    static func orders(mode: ResponseMode = .static, delay: Int = 0, scenarios: [Scenario] = []) throws -> Service {
        try Service(
            id: ordersID(),
            name: "Orders",
            mockURL: "http://api.example.com/orders",
            responseMode: mode,
            delayMillis: delay,
            scenarios: scenarios
        )
    }

    /// Returns the service `Billing` with the scenario `paid`, in dynamic mode without a delay.
    static func billing() throws -> Service {
        try Service(
            id: .named("svc-billing"),
            name: "Billing",
            mockURL: "billing",
            responseMode: .dynamic,
            scenarios: [scenario("paid")]
        )
    }

    /// Returns a plan.
    static func plan(
        _ name: String,
        id: String,
        description: String? = nil,
        tags: [String] = [],
        items: [PlanItem] = []
    ) throws -> Plan {
        try Plan(id: .named(id), name: name, description: description, tags: Tags(tags), items: items)
    }

    /// Returns the plan `Gold path` with the description `Everything gold`, the tag `demo`, and two items: one
    /// that puts `Customers` into static mode with the default scenario `gold` and a delay of 250 ms, and one
    /// that puts `Orders` into proxy mode without a delay and names no scenario.
    static func goldPath() throws -> Plan {
        try plan("Gold path", id: "plan-gold", description: "Everything gold", tags: ["demo"], items: [
            PlanItem(serviceName: "Customers", scenarioName: "gold", responseMode: .static, delayMillis: 250),
            PlanItem(serviceName: "Orders")
        ])
    }

    /// Returns the plan `Error path` with the given items.
    static func errorPath(items: [PlanItem]) throws -> Plan {
        try plan("Error path", id: "plan-error", items: items)
    }

    /// Returns definitions with the given services and plans. The settings designate the plan with the given
    /// identifier as the default plan, or no plan.
    static func definitions(
        _ services: [Service],
        plans: [Plan] = [],
        defaultPlan: String? = nil
    ) throws -> Definitions {
        try Definitions(
            services: services,
            plans: plans,
            settings: Settings(defaultPlanID: defaultPlan.map { try .named($0) })
        )
    }

    /// Returns a store with in-memory storage that holds the definitions.
    static func store(_ definitions: Definitions) throws -> DefinitionStore {
        try DefinitionStore(storage: InMemoryDefinitionStorage(definitions))
    }

    /// Returns a model for the store that has read the store once, as the view does when it appears.
    @MainActor
    static func model(for store: DefinitionStore) async -> ScreenModel {
        let model = ScreenModel(store: store)
        await model.refresh()
        return model
    }

    /// Returns the definitions document that holds the definitions, as an app imports it.
    static func document(_ definitions: Definitions) throws -> Data {
        try DefinitionsDocument.data(for: definitions)
    }
}

/// Storage for tests, which records what it is given, and which can refuse to save a record of picks.
final class RecordingStorage: DefinitionStorage {
    private struct State: Sendable {
        var held: Definitions
        var saves = [Definitions]()
        var record: Data?
        var recordSaves = [Data?]()
        var refusesToSaveRecords: Bool
    }

    /// What the storage says when it refuses to save a record.
    static let refusal = "The storage refuses to save a record."

    private let state: OSAllocatedUnfairLock<State>

    init(holding definitions: Definitions = .empty, refusesToSaveRecords: Bool = false) {
        state = OSAllocatedUnfairLock(
            initialState: State(held: definitions, refusesToSaveRecords: refusesToSaveRecords)
        )
    }

    /// The definitions of every save, in the order of the saves.
    var saves: [Definitions] {
        state.withLock { $0.saves }
    }

    /// What the storage was given at every save of a record, in the order of the saves. `nil` stands for
    /// being told to keep no record.
    var recordSaves: [Data?] {
        state.withLock { $0.recordSaves }
    }

    /// Lets the storage refuse to save and to remove a record from now on.
    func stopSavingRecords() {
        state.withLock { $0.refusesToSaveRecords = true }
    }

    func load() -> Definitions {
        state.withLock { $0.held }
    }

    func save(_ definitions: Definitions) {
        state.withLock { state in
            state.held = definitions
            state.saves.append(definitions)
        }
    }

    func loadPickRecord() -> Data? {
        state.withLock { $0.record }
    }

    func savePickRecord(_ record: Data?) throws(StorageFailure) {
        guard state.withLock({ $0.refusesToSaveRecords }) == false else {
            throw StorageFailure(Self.refusal)
        }
        state.withLock { state in
            state.record = record
            state.recordSaves.append(record)
        }
    }
}
#endif
