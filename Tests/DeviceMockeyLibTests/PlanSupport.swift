import DeviceMockeyLib
import Foundation
import Testing

/// Definitions for the tests of plans. The services are those of `PlanApplicationTest` of Mockey Redux, and
/// each can be reached through a real URL.
enum Planned {
    /// The real URL of the service `Customers`.
    static let customersURL = "https://api.example.com/customers/{id}"

    /// The real URL of the service `Orders`.
    static let ordersURL = "https://api.example.com/orders"

    /// The item that puts `Customers` into static mode with the default scenario `gold` and no delay.
    static let goldItem = PlanItem(serviceName: "Customers", scenarioName: "gold", responseMode: .static)

    /// Returns the scenario `silver` of `Customers`, whose response body is its name.
    static func silver() throws -> Scenario {
        try Mock.scenario("silver", body: "silver")
    }

    /// Returns the scenario `gold` of `Customers`, whose response body is its name.
    static func gold() throws -> Scenario {
        try Mock.scenario("gold", body: "gold")
    }

    /// Returns the service `Customers` with the scenarios `silver` and `gold`: in proxy mode with the default
    /// scenario `silver` and a delay of 250 ms, unless other settings are given.
    static func customers(
        mode: ResponseMode = .proxy,
        delay: Int = 250,
        defaultScenario: String = "silver"
    ) throws -> Service {
        try Mock.service(
            "Customers",
            mockURL: "customer/{id}",
            realURLs: [customersURL],
            mode: mode,
            delay: delay,
            scenarios: [silver(), gold()],
            defaultScenario: defaultScenario
        )
    }

    /// Returns the service `Orders` with the scenarios `ok` and `failed`: in dynamic mode with the default
    /// scenario `ok` and a delay of 40 ms, unless other settings are given.
    static func orders(
        mode: ResponseMode = .dynamic,
        delay: Int = 40,
        defaultScenario: String = "ok"
    ) throws -> Service {
        try Mock.service(
            "Orders",
            mockURL: "orders",
            realURLs: [ordersURL],
            mode: mode,
            delay: delay,
            scenarios: [Mock.scenario("ok", body: "ok"), Mock.scenario("failed", body: "failed", status: 500)],
            defaultScenario: defaultScenario
        )
    }

    /// Returns the service `Billing`, which has no scenarios: in proxy mode without a delay, unless other
    /// settings are given.
    static func billing(mode: ResponseMode = .proxy, delay: Int = 0) throws -> Service {
        try Mock.service("Billing", mockURL: "http://api.example.com/billing", mode: mode, delay: delay)
    }

    /// Returns the services `Customers`, `Orders`, and `Billing` as definitions without anything else.
    static func services() throws -> Definitions {
        try Definitions(services: [customers(), orders(), billing()])
    }

    /// Returns the plan `Gold path` with the identifier `plan-gold`. It puts `Customers` and `Orders` into
    /// static mode without a delay, with the default scenarios `gold` and `ok`.
    static func goldPath() throws -> Plan {
        try Mock.plan("Gold path", id: "plan-gold", items: [
            goldItem,
            PlanItem(serviceName: "Orders", scenarioName: "ok", responseMode: .static)
        ])
    }

    /// Returns the plan `Error path` with the identifier `plan-error`, which names the same services as
    /// `Gold path`. It puts `Customers` into proxy mode and leaves its default scenario, and it puts `Orders`
    /// into static mode with the default scenario `failed`. Neither service gets a delay.
    static func errorPath() throws -> Plan {
        try Mock.plan("Error path", id: "plan-error", items: [
            PlanItem(serviceName: "Customers"),
            PlanItem(serviceName: "Orders", scenarioName: "failed", responseMode: .static)
        ])
    }

    /// Returns the three services with the settings that `Gold path` gives to `Customers` and `Orders`.
    static func goldServices() throws -> [Service] {
        try [
            customers(mode: .static, delay: 0, defaultScenario: "gold"),
            orders(mode: .static, delay: 0, defaultScenario: "ok"),
            billing()
        ]
    }

    /// Returns the three services with the given plans. The settings designate the plan with the given
    /// identifier as the default plan, or no plan.
    static func definitions(plans: [Plan], defaultPlan: String? = nil) throws -> Definitions {
        try Definitions(
            services: services().services,
            plans: plans,
            settings: Settings(defaultPlanID: defaultPlan.map { try .named($0) })
        )
    }
}
