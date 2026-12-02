@testable import DeviceMockeyLib
import Foundation

/// Definitions for the tests of picks. The services are those of the tests of plans: `Customers` with the
/// scenarios `silver` and `gold`, `Orders` with the scenarios `ok` and `failed`, and `Billing`.
enum Picking {
    /// Returns the identifier of the service `Customers`.
    static func customers() throws -> ServiceID {
        try .named("svc-Customers")
    }

    /// Returns the identifier of the service `Orders`.
    static func orders() throws -> ServiceID {
        try .named("svc-Orders")
    }

    /// Returns the identifier of the scenario with the given name.
    static func scenario(_ name: String) throws -> ScenarioID {
        try .named("scn-\(name)")
    }

    /// Returns the plan `Gold path` with the identifier `plan-gold`. It puts `Customers` into static mode
    /// with the default scenario `gold` and a delay of 250 ms, and it names no other service.
    static func goldPath() throws -> Plan {
        try Mock.plan("Gold path", id: "plan-gold", items: [
            PlanItem(serviceName: "Customers", scenarioName: "gold", responseMode: .static, delayMillis: 250)
        ])
    }

    /// Returns the plan `Error path` with the identifier `plan-error`. It puts `Customers` into dynamic mode
    /// with the default scenario `silver` and a delay of 70 ms, and it names no other service.
    static func errorPath() throws -> Plan {
        try Mock.plan("Error path", id: "plan-error", items: [
            PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .dynamic, delayMillis: 70)
        ])
    }

    /// Returns the three services with the plans `Gold path` and `Error path`. `Gold path` is the default
    /// plan, unless another identifier or none is given.
    static func definitions(defaultPlan: String? = "plan-gold") throws -> Definitions {
        try Planned.definitions(plans: [goldPath(), errorPath()], defaultPlan: defaultPlan)
    }

    /// Returns what a load of `definitions()` makes current: `Customers` has the settings of `Gold path`,
    /// and everything else is as the definitions state it.
    static func loaded() throws -> Definitions {
        try loaded(customers: Planned.customers(mode: .static, delay: 250, defaultScenario: "gold"))
    }

    /// Returns what a load of `definitions()` makes current, with the given service in the place of
    /// `Customers`.
    static func loaded(customers: Service) throws -> Definitions {
        let stated = try definitions()
        return try Definitions(
            services: [customers, Planned.orders(), Planned.billing()],
            plans: stated.plans,
            settings: stated.settings
        )
    }

    /// Returns the definitions document that holds the definitions.
    static func document(_ definitions: Definitions) throws -> Data {
        try DefinitionsDocument.data(for: definitions)
    }

    /// Returns picks that hold the given settings for the given service, and nothing else.
    static func picks(_ settings: PickedSettings, for service: ServiceID) -> Picks {
        var picks = Picks()
        picks.add(settings, for: service)
        return picks
    }

    /// Returns the record of the picks, made for the given definitions, as the storage keeps it.
    static func record(_ picks: Picks, for definitions: Definitions) throws -> Data {
        try PickRecord(fingerprint: definitions.fingerprint(), picks: picks).data()
    }

    /// Returns the picks of the record that the bytes are, or `nil` when the bytes are no record.
    static func picks(in record: Data?) -> Picks? {
        record.flatMap { PickRecord(data: $0) }?.picks
    }
}
