#if os(iOS)
#if DEBUG
import DeviceMockeyLib
import SwiftUI

/// Definitions and stores for the previews of the screens. The module builds them in code, with the public
/// initializers of the engine, so a preview depends on no file and on no service.
///
/// The file is compiled for debug builds only.
enum PreviewData {
    /// What is picked in a store of the previews.
    enum Picked: Hashable, Sendable {
        /// Nothing is picked.
        case nothing

        /// A default scenario, a response mode, and a delay are picked for `Customers`, and a delay is picked
        /// for `Orders`.
        case settings

        /// The same settings are picked, and the plan `Gold path` was applied afterwards. It gave every
        /// picked setting another value.
        case settingsThatAPlanChanged
    }

    /// The identifier of the service `Customers`, which has everything that a service can have.
    static let customersID: ServiceID = identifier("svc-customers")

    /// The identifier of the service `Orders`, which has no scenario.
    static let ordersID: ServiceID = identifier("svc-orders")

    /// The identifier of the service with a long name, which has a name, a mock URL pattern, and the three
    /// settings, and nothing else.
    static let loyaltyID: ServiceID = identifier("svc-loyalty")

    /// The identifier of the plan `Gold path`, which is the default plan. Everything of it can be applied.
    static let goldPathID: PlanID = identifier("plan-gold")

    /// The identifier of the plan `Error path`, which names a service and a scenario that do not exist.
    static let errorPathID: PlanID = identifier("plan-error")

    /// The rows of the three plans of `definitions`, for a preview in which every plan is open.
    static let everyPlanRow: Set<RowID<Plan>> = Set(definitions.plans.map { RowID(definition: $0.id, position: 0) })

    /// Definitions with a service in each response mode, a service without scenarios, a service with a long
    /// name, and three plans, of which `Gold path` is the default plan.
    static let definitions = Definitions(
        services: [customers(), orders, billing, inventory, loyalty],
        plans: [goldPath, errorPath, quietPath],
        settings: Settings(defaultPlanID: goldPathID)
    )

    /// The services of `definitions` without a plan.
    static let definitionsWithoutPlans = Definitions(services: definitions.services)

    /// Definitions in which two services, two scenarios of `Customers`, and two plans have one identifier
    /// each.
    static let definitionsWithSharedIdentifiers = Definitions(
        services: [
            customers(extraScenarios: [Scenario(id: identifier("scn-gold"), name: "gold copy")]),
            Service(id: customersID, name: "Customers copy", mockURL: "customers"),
            orders
        ],
        plans: [goldPath, Plan(id: goldPathID, name: "Gold path copy")],
        settings: Settings(defaultPlanID: goldPathID)
    )

    /// Returns a store with in-memory storage that holds the definitions, in which the given settings are
    /// picked.
    ///
    /// The picks are made with the store, because picks can be read and not created outside the engine.
    static func store(
        holding definitions: Definitions = PreviewData.definitions,
        picked: Picked = .nothing
    ) async -> DefinitionStore {
        do {
            let store = try DefinitionStore(storage: InMemoryDefinitionStorage(definitions))
            guard picked != .nothing else {
                return store
            }
            try await store.pickDefaultScenario(identifier("scn-silver"), for: customersID)
            try await store.pickResponseMode(.dynamic, for: customersID)
            try await store.pickDelay(milliseconds: 500, for: customersID)
            try await store.pickDelay(milliseconds: 500, for: ordersID)
            if picked == .settingsThatAPlanChanged {
                try await store.applyPlan(goldPathID)
            }
            return store
        } catch {
            preconditionFailure("The preview data names something that its definitions do not hold: \(error)")
        }
    }

    /// Returns what the screens read from a store that holds the definitions, in which the given settings
    /// are picked.
    static func reading(
        of definitions: Definitions = PreviewData.definitions,
        picked: Picked = .nothing
    ) async -> StoreReading {
        await store(holding: definitions, picked: picked).reading()
    }

    // MARK: The services

    private static func customers(extraScenarios: [Scenario] = []) -> Service {
        Service(
            id: customersID,
            name: "Customers",
            mockURL: "customer/{id}",
            description: "Customer directory",
            realURLs: ["http://qa1.example.com/customers/{id}", "http://qa2.example.com/customers/{id}"],
            defaultRealURLIndex: 1,
            responseMode: .static,
            delayMillis: 250,
            tags: Tags(["crm"]),
            scenarios: [
                Scenario(id: identifier("scn-silver"), name: "silver"),
                Scenario(id: identifier("scn-gold"), name: "gold"),
                Scenario(
                    id: identifier("scn-gold-customer"),
                    name: "gold customer",
                    statusCode: 201,
                    matchCriterion: .text(text("ABC123")),
                    methodRestriction: "POST",
                    delayMillis: 500
                ),
                Scenario(id: identifier("scn-by-rules"), name: "by rules", matchCriterion: .rules(source: "{}")),
                Scenario(id: identifier("scn-error"), name: "error", statusCode: 500)
            ] + extraScenarios,
            defaultScenarioID: identifier("scn-gold"),
            errorScenarioID: identifier("scn-error")
        )
    }

    private static let orders = Service(
        id: ordersID,
        name: "Orders",
        mockURL: "http://api.example.com/orders",
        responseMode: .static
    )

    private static let billing = Service(
        id: identifier("svc-billing"),
        name: "Billing",
        mockURL: "billing/{account}",
        responseMode: .dynamic,
        tags: Tags(["finance", "demo"]),
        scenarios: [
            Scenario(id: identifier("scn-paid"), name: "paid"),
            Scenario(id: identifier("scn-overdue"), name: "overdue", statusCode: 402, matchCriterion: .text(text("overdue")))
        ]
    )

    private static let inventory = Service(
        id: identifier("svc-inventory"),
        name: "Inventory",
        mockURL: "inventory/{item}",
        realURLs: ["https://inventory.example.com/items/{item}"],
        responseMode: .proxy,
        scenarios: [
            Scenario(id: identifier("scn-in-stock"), name: "in stock"),
            Scenario(id: identifier("scn-sold-out"), name: "sold out", statusCode: 404)
        ]
    )

    /// A service whose name has 60 characters.
    private static let loyalty = Service(
        id: loyaltyID,
        name: "Customer loyalty and rewards program enrollment status check",
        mockURL: "loyalty/{customer}/enrollment/status",
        responseMode: .static,
        delayMillis: 1_200,
        scenarios: [Scenario(id: identifier("scn-enrolled"), name: "enrolled")]
    )

    // MARK: The plans

    private static let goldPath = Plan(
        id: goldPathID,
        name: "Gold path",
        description: "Everything gold",
        tags: Tags(["demo"]),
        items: [
            PlanItem(serviceName: "Customers", scenarioName: "gold", responseMode: .static, delayMillis: 250),
            PlanItem(serviceName: "Orders")
        ]
    )

    private static let errorPath = Plan(
        id: errorPathID,
        name: "Error path",
        description: "Names a service and a scenario that the definitions do not hold",
        items: [
            PlanItem(serviceName: "Shipping", scenarioName: "lost", responseMode: .static),
            PlanItem(serviceName: "Customers", scenarioName: "platinum", responseMode: .dynamic, delayMillis: 70)
        ]
    )

    private static let quietPath = Plan(id: identifier("plan-quiet"), name: "Quiet path")

    // MARK: Values that cannot be blank

    private static func identifier<Definition>(_ text: String) -> Identifier<Definition> {
        guard let identifier = Identifier<Definition>(rawValue: text) else {
            preconditionFailure("The preview data states a blank identifier.")
        }
        return identifier
    }

    private static func text(_ text: String) -> NonBlankText {
        guard let text = NonBlankText(rawValue: text) else {
            preconditionFailure("The preview data states a blank text.")
        }
        return text
    }
}

/// Shows a screen in a preview: as the first screen of a navigation stack, with a model that has read a store
/// of the preview data, and with a router.
struct PreviewHost<Content: View>: View {
    @Environment(\.style) private var style
    @State private var model: ScreenModel?
    @State private var router = Router()
    private let definitions: Definitions
    private let picked: PreviewData.Picked
    private let prepare: @MainActor (ScreenModel) async -> Void
    private let content: Content

    /// Creates the host of a screen.
    ///
    /// - Parameters:
    ///   - definitions: The definitions that the store of the preview holds.
    ///   - picked: What is picked in that store.
    ///   - prepare: What is done with the model before the screen is shown, such as applying a plan.
    ///   - content: The screen.
    init(
        _ definitions: Definitions = PreviewData.definitions,
        picked: PreviewData.Picked = .nothing,
        prepare: @escaping @MainActor (ScreenModel) async -> Void = { _ in },
        @ViewBuilder content: () -> Content
    ) {
        self.definitions = definitions
        self.picked = picked
        self.prepare = prepare
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            if model != nil {
                content
                    .routeDestinations()
            }
        }
        // A pushed screen is no part of the first screen, so the stack is given the model and the router.
        .environment(model)
        .environment(router)
        .tint(style.tint)
        .environment(\.locale, Texts.locale)
        .task {
            let model = ScreenModel(store: await PreviewData.store(holding: definitions, picked: picked))
            await model.refresh()
            await prepare(model)
            self.model = model
        }
    }
}
#endif
#endif
