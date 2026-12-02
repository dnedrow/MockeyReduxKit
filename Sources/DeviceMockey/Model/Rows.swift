#if os(iOS)
import DeviceMockeyLib

// The rows of the lists of the screens, and what the screens show of one service. The model derives them
// once for each reading of the store, so no screen derives anything in its `body`.
//
// A row states what its screen shows and marks. It states no text of the screens: those are in `Texts.swift`.

/// The identity of a row: the identifier of its definition, and its position among the definitions with that
/// identifier.
///
/// A document can give one identifier to several services, to several scenarios of one service, and to
/// several plans. The identity of a row is distinct all the same, and it stays the same from one reading to
/// the next as long as the definitions keep their order.
struct RowID<Definition>: Hashable, Sendable {
    /// The identifier of the definition.
    let definition: Identifier<Definition>

    /// How many definitions before this one have the identifier. The first one has the position 0.
    let position: Int

    /// Whether no earlier definition has the identifier.
    ///
    /// The store finds a definition by its identifier and takes the first one. A row that is not the first
    /// with its identifier is therefore shown, and it cannot be used.
    var isFirst: Bool {
        position == 0
    }
}

/// The identity of a row whose content has no identifier, such as an item of a plan: a text of the row, and
/// its position among the rows with that text.
struct TextRowID: Hashable, Sendable {
    /// The text that tells the row apart, such as the service name of an item.
    let text: String

    /// How many rows before this one have the text.
    let position: Int
}

extension Sequence {
    /// Returns each element with its position among the elements with the same key: 0 for the first element
    /// with a key, 1 for the second, and so on. The elements keep their order.
    func numbered<Key: Hashable>(by key: (Element) -> Key) -> [(element: Element, position: Int)] {
        var counts = [Key: Int]()
        return map { element in
            let position = counts[key(element), default: 0]
            counts[key(element)] = position + 1
            return (element, position)
        }
    }
}

// MARK: - The rows of one reading

/// Everything that the screens show of one reading of the store.
struct Rows: Hashable, Sendable {
    /// The rows of the Services screen: every service, in the order of the definitions.
    let services: [ServiceRow]

    /// The rows of the Plans screen: every plan, in the order of the definitions.
    let plans: [PlanRow]

    /// The rows of the Reset picks screen: every service that has a pick, in the order of the definitions.
    let picks: [PickRow]

    private let details: [ServiceID: ServiceDetail]

    /// The rows of a store without definitions and without picks.
    static let empty = Rows(.empty)

    /// Derives the rows from a reading of the store.
    ///
    /// The picks of a service are those of its identifier, and a pick is made for the first of several
    /// services with one identifier. Only that service is marked as picked, and only it has a detail.
    init(_ reading: StoreReading) {
        let services = reading.definitions.services.numbered(by: \.id)
        var details = [ServiceID: ServiceDetail]()
        var picks = [PickRow]()
        for (service, position) in services where position == 0 {
            let picked = reading.picks.settings[service.id]
            details[service.id] = ServiceDetail(service, picked: picked)
            if let row = PickRow(service, picked: picked) {
                picks.append(row)
            }
        }
        let defaultPlanID = reading.definitions.defaultPlan?.id
        self.services = services.map { service, position in
            ServiceRow(service, position: position, hasPicks: position == 0 && reading.picks.settings[service.id] != nil)
        }
        self.plans = reading.definitions.plans.numbered(by: \.id).map { plan, position in
            PlanRow(plan, position: position, isDefault: position == 0 && plan.id == defaultPlanID)
        }
        self.picks = picks
        self.details = details
    }

    /// Returns what the Service settings screen and the Scenarios screen show of the service with the
    /// identifier, or `nil` when the definitions hold no such service. Of several services with the
    /// identifier, it is the one that the definitions list first.
    func detail(of service: ServiceID) -> ServiceDetail? {
        details[service]
    }
}

// MARK: - The Services screen

/// The row of a service on the Services screen.
struct ServiceRow: Identifiable, Hashable, Sendable {
    /// The identity of the row.
    let id: RowID<Service>

    /// The name of the service.
    let name: String

    /// The mock URL pattern of the service.
    let mockURL: String

    /// The mode in which the service is handled, which is proxy for a service without scenarios.
    let mode: ResponseMode

    /// The name of the default scenario, or `nil` for a service without scenarios.
    let defaultScenarioName: String?

    /// The delay of the service in milliseconds. A delay that is not greater than 0 is no delay.
    let delayMillis: Int

    /// Whether at least one setting is picked for the service.
    let hasPicks: Bool

    /// The real URLs of the service, which a search looks at.
    let realURLs: [String]

    /// The tags of the service, which a search looks at.
    let tags: Tags

    init(_ service: Service, position: Int, hasPicks: Bool) {
        id = RowID(definition: service.id, position: position)
        name = service.name
        mockURL = service.mockURL
        mode = service.effectiveResponseMode
        defaultScenarioName = service.defaultScenario?.name
        delayMillis = service.delayMillis
        self.hasPicks = hasPicks
        realURLs = service.realURLs
        tags = service.tags
    }

    /// Whether the service has a delay, which the row shows.
    var hasDelay: Bool {
        delayMillis > 0
    }

    /// The route of the Service settings screen of the service, or `nil` when an earlier service has its
    /// identifier.
    var route: Route? {
        id.isFirst ? .serviceSettings(id.definition) : nil
    }

    /// What assistive technologies read for the row, as one element.
    var spokenText: String {
        Texts.serviceRow(
            name: name,
            mode: mode,
            defaultScenarioName: defaultScenarioName,
            delayMillis: delayMillis,
            hasPicks: hasPicks,
            sharesIdentifier: id.isFirst == false
        )
    }
}

// MARK: - The Service settings screen and the Scenarios screen

/// A setting of a service that can be picked: its value as the current definitions state it, and the value
/// that was picked for it.
struct PickableSetting<Value: Hashable & Sendable>: Hashable, Sendable {
    /// The value of the setting as the current definitions state it, which is what the engine answers with.
    let value: Value

    /// The value that was picked, or `nil` when the setting is not picked.
    let picked: Value?

    /// Whether the setting is picked.
    var isPicked: Bool {
        picked != nil
    }

    /// The value that was picked, when a plan was applied after the pick and gave the setting another value.
    /// It is `nil` for a setting that is not picked, and for one that still has its picked value.
    var pickedBeforeAPlan: Value? {
        picked.flatMap { $0 == value ? nil : $0 }
    }
}

/// A scenario by its identifier and its name.
struct NamedScenario: Hashable, Sendable {
    /// The identifier of the scenario.
    let id: ScenarioID

    /// The name of the scenario.
    let name: String
}

/// A real URL of a service on the Service settings screen.
struct RealURLRow: Identifiable, Hashable, Sendable {
    /// The identity of the row.
    let id: TextRowID

    /// The URL.
    let url: String

    /// Whether the service designates the URL as the default one.
    let isDefault: Bool
}

/// What the Service settings screen and the Scenarios screen show of one service.
struct ServiceDetail: Hashable, Sendable {
    /// The identifier of the service.
    let id: ServiceID

    /// The name of the service.
    let name: String

    /// The description of the service, or `nil` when it has none.
    let description: String?

    /// The mock URL pattern of the service.
    let mockURL: String

    /// The real URLs of the service, in their order.
    let realURLs: [RealURLRow]

    /// The tags of the service.
    let tags: Tags

    /// The mode in which the service is handled, which is proxy for a service without scenarios.
    let handledMode: ResponseMode

    /// The response mode of the service.
    let responseMode: PickableSetting<ResponseMode>

    /// The default scenario of the service, or `nil` for a service without scenarios.
    let defaultScenario: PickableSetting<NamedScenario>?

    /// The delay of the service in milliseconds.
    let delay: PickableSetting<Int>

    /// The rows of the Scenarios screen: every scenario of the service, in the order of the service.
    let scenarios: [ScenarioRow]

    /// Derives what the screens show of a service.
    ///
    /// - Parameters:
    ///   - service: The service, as the current definitions state it.
    ///   - picked: The settings that are picked for the service, or `nil` when nothing is picked for it.
    init(_ service: Service, picked: PickedSettings?) {
        id = service.id
        name = service.name
        description = service.description
        mockURL = service.mockURL
        tags = service.tags
        handledMode = service.effectiveResponseMode
        realURLs = service.realURLs.numbered { $0 }.enumerated().map { index, url in
            RealURLRow(
                id: TextRowID(text: url.element, position: url.position),
                url: url.element,
                isDefault: index == service.defaultRealURLIndex
            )
        }
        responseMode = PickableSetting(value: service.responseMode, picked: picked?.responseMode)
        delay = PickableSetting(value: service.delayMillis, picked: picked?.delayMillis)

        let current = service.defaultScenario
        let errorScenario = service.errorScenario
        let pickedID = picked?.defaultScenarioID
        defaultScenario = current.map { current in
            let picked = pickedID.map { id in
                NamedScenario(id: id, name: service.scenarios.first { $0.id == id }?.name ?? id.rawValue)
            }
            return PickableSetting(value: NamedScenario(id: current.id, name: current.name), picked: picked)
        }
        scenarios = service.scenarios.numbered(by: \.id).map { scenario, position in
            ScenarioRow(
                scenario,
                position: position,
                isDefault: position == 0 && scenario.id == current?.id,
                isError: position == 0 && scenario.id == errorScenario?.id,
                isPicked: position == 0 && scenario.id == pickedID
            )
        }
    }

    /// Whether the service has a scenario. A service without one is forwarded in every mode, and it has no
    /// Scenarios screen.
    var hasScenarios: Bool {
        scenarios.isEmpty == false
    }

    /// The route of the Scenarios screen of the service.
    var scenariosRoute: Route {
        .scenarios(id)
    }
}

/// The row of a scenario on the Scenarios screen.
struct ScenarioRow: Identifiable, Hashable, Sendable {
    /// The identity of the row.
    let id: RowID<Scenario>

    /// The name of the scenario.
    let name: String

    /// The HTTP status code of the response of the scenario.
    let statusCode: Int

    /// What a request must contain for the scenario to answer it in dynamic mode.
    let criterion: MatchCriterion

    /// The HTTP method that the scenario is restricted to, or `nil` for every method.
    let methodRestriction: String?

    /// The delay of the scenario in milliseconds. A delay that is not greater than 0 is no delay.
    let delayMillis: Int

    /// Whether the scenario is the default scenario of its service.
    let isDefault: Bool

    /// Whether the scenario is the error scenario of its service.
    let isError: Bool

    /// Whether the scenario is picked as the default scenario of its service. After a plan was applied over
    /// the pick, that is another scenario than the default scenario.
    let isPicked: Bool

    init(_ scenario: Scenario, position: Int, isDefault: Bool, isError: Bool, isPicked: Bool) {
        id = RowID(definition: scenario.id, position: position)
        name = scenario.name
        statusCode = scenario.statusCode
        criterion = scenario.matchCriterion
        methodRestriction = scenario.methodRestriction
        delayMillis = scenario.delayMillis
        self.isDefault = isDefault
        self.isError = isError
        self.isPicked = isPicked
    }

    /// Whether the scenario has a delay, which the row shows.
    var hasDelay: Bool {
        delayMillis > 0
    }

    /// Whether the person can choose the scenario as the default scenario. A scenario whose identifier an
    /// earlier scenario of the service has cannot be chosen.
    var canBeChosen: Bool {
        id.isFirst
    }
}

// MARK: - The Plans screen

/// The row of a plan on the Plans screen.
struct PlanRow: Identifiable, Hashable, Sendable {
    /// The identity of the row.
    let id: RowID<Plan>

    /// The name of the plan.
    let name: String

    /// The description of the plan, or `nil` when it has none.
    let description: String?

    /// The tags of the plan.
    let tags: Tags

    /// The items of the plan, in the order of the plan.
    let items: [PlanItemRow]

    /// Whether the plan is the default plan.
    let isDefault: Bool

    init(_ plan: Plan, position: Int, isDefault: Bool) {
        id = RowID(definition: plan.id, position: position)
        name = plan.name
        description = plan.description
        tags = plan.tags
        items = plan.items.numbered(by: \.serviceName).map { item, position in
            PlanItemRow(item, position: position)
        }
        self.isDefault = isDefault
    }

    /// Whether the person can apply and pick the plan. A plan whose identifier an earlier plan has can be
    /// neither.
    var canBeUsed: Bool {
        id.isFirst
    }
}

/// The row of an item of a plan on the Plans screen.
struct PlanItemRow: Identifiable, Hashable, Sendable {
    /// The identity of the row: the service name of the item, and its position among the items of the plan
    /// with that service name.
    let id: TextRowID

    /// The name of the service that the item is for.
    let serviceName: String

    /// The name of the scenario that the item makes the default scenario, or `nil` for an item that leaves
    /// the default scenario as it is.
    let scenarioName: String?

    /// The response mode that the item gives to the service.
    let responseMode: ResponseMode

    /// The delay in milliseconds that the item gives to the service.
    let delayMillis: Int

    init(_ item: PlanItem, position: Int) {
        id = TextRowID(text: item.serviceName, position: position)
        serviceName = item.serviceName
        scenarioName = item.scenarioName
        responseMode = item.responseMode
        delayMillis = item.delayMillis
    }

    /// What assistive technologies read for the row, as one element.
    var spokenText: String {
        Texts.planItem(serviceName: serviceName, mode: responseMode, scenarioName: scenarioName, delayMillis: delayMillis)
    }
}

// MARK: - The Reset picks screen

/// The row of a service that has picks on the Reset picks screen.
struct PickRow: Identifiable, Hashable, Sendable {
    /// The identifier of the service. A pick is made for the first of several services with one identifier,
    /// so the identifier is distinct among the rows.
    let id: ServiceID

    /// The name of the service.
    let serviceName: String

    /// The settings that are picked for the service: the default scenario, the response mode, and the delay,
    /// in that order. A setting that is not picked is left out.
    let settings: [PickedSettingRow]

    /// Derives the row of a service, or `nil` for a service for which nothing is picked.
    ///
    /// - Parameters:
    ///   - service: The service, as the current definitions state it.
    ///   - picked: The settings that are picked for the service, or `nil` when nothing is picked for it.
    init?(_ service: Service, picked: PickedSettings?) {
        guard let picked else {
            return nil
        }
        var settings = [PickedSettingRow]()
        if let scenarioID = picked.defaultScenarioID {
            let name = service.scenarios.first { $0.id == scenarioID }?.name ?? scenarioID.rawValue
            settings.append(PickedSettingRow(
                value: .defaultScenario(name: name),
                planChangedSince: scenarioID != service.defaultScenario?.id
            ))
        }
        if let mode = picked.responseMode {
            settings.append(PickedSettingRow(value: .responseMode(mode), planChangedSince: mode != service.responseMode))
        }
        if let delay = picked.delayMillis {
            settings.append(PickedSettingRow(
                value: .delay(milliseconds: delay),
                planChangedSince: delay != service.delayMillis
            ))
        }
        guard settings.isEmpty == false else {
            return nil
        }
        id = service.id
        serviceName = service.name
        self.settings = settings
    }

    /// The route of the Service settings screen of the service.
    var route: Route {
        .serviceSettings(id)
    }
}

/// A picked setting of a service on the Reset picks screen: the value that was picked, and whether a plan
/// changed the setting since.
struct PickedSettingRow: Identifiable, Hashable, Sendable {
    /// The value that was picked for a setting.
    enum Value: Hashable, Sendable {
        /// The scenario with the name was picked as the default scenario.
        case defaultScenario(name: String)

        /// The response mode was picked.
        case responseMode(ResponseMode)

        /// The delay in milliseconds was picked.
        case delay(milliseconds: Int)
    }

    /// The value that was picked.
    let value: Value

    /// Whether a plan was applied after the pick and gave the setting another value. The row shows the
    /// picked value all the same, because that is what is remembered.
    let planChangedSince: Bool

    /// The setting that the value was picked for. A service has one row for each setting at most.
    var id: Texts.Setting {
        switch value {
        case .defaultScenario: .defaultScenario
        case .responseMode: .responseMode
        case .delay: .delay
        }
    }
}
#endif
