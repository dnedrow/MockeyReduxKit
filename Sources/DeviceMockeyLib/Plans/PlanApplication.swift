extension Definitions {
    /// Returns these definitions with the plan applied, and the report of that.
    ///
    /// Each item of the plan puts the service that it names into the state of the item: the service gets the
    /// delay and the response mode of the item, and the scenario that the item names becomes its default
    /// scenario. The items apply in their order, each to the result of the items before it, so of several
    /// items for one service the last one counts. Every service that no item names stays as it is, and so
    /// does everything else that the definitions hold.
    ///
    /// An item that names no service is skipped. An item that names no scenario of its service leaves the
    /// default scenario of that service as it is, and it gives the service its delay and its response mode
    /// all the same. The report names both. An item without a scenario name leaves the default scenario as it
    /// is as well, and there is nothing to report about it.
    func applying(_ plan: Plan) -> (definitions: Definitions, report: PlanApplyReport) {
        let applied = applied(plan)
        return (applied.definitions, applied.report)
    }

    /// Returns what applying the plan to these definitions gives, as `applying(_:)` does, together with the
    /// settings that the items of the plan gave to services.
    ///
    /// Every item that was not skipped gives its service a response mode and a delay. It gives a default
    /// scenario as well when it names a scenario of that service. The settings are in the order of the items,
    /// so whoever adds them to picks in that order lets the last of several items for one service count.
    func applied(_ plan: Plan) -> AppliedPlan {
        var result = self
        var skippedItems = [PlanItem]()
        var unresolvedScenarios = [UnresolvedScenario]()
        var given = [ServicePick]()
        for item in plan.items {
            guard let service = result.service(named: item.serviceName) else {
                skippedItems.append(item)
                continue
            }
            let scenario = item.scenarioName.flatMap { service.scenario(named: $0) }
            if let scenarioName = item.scenarioName, scenario == nil {
                unresolvedScenarios.append(UnresolvedScenario(serviceName: service.name, scenarioName: scenarioName))
            }
            let changed = service.with(
                responseMode: item.responseMode,
                delayMillis: item.delayMillis,
                defaultScenarioID: scenario?.id ?? service.defaultScenarioID
            )
            result = result.replacing(service, with: changed)
            let settings = PickedSettings(
                defaultScenarioID: scenario?.id,
                responseMode: item.responseMode,
                delayMillis: item.delayMillis
            )
            given.append(ServicePick(service: service.id, settings: settings))
        }
        let report = PlanApplyReport(plan: plan, skippedItems: skippedItems, unresolvedScenarios: unresolvedScenarios)
        return AppliedPlan(definitions: result, report: report, given: given)
    }

    /// Returns these definitions with their default plan applied, as `applying(_:)` applies a plan, and the
    /// report of that. Definitions without a default plan are returned as they are, with `nil` for the
    /// report. Definitions get their default plan applied whenever they are loaded.
    func applyingDefaultPlan() -> (definitions: Definitions, report: PlanApplyReport?) {
        guard let plan = defaultPlan else {
            return (self, nil)
        }
        let applied = applying(plan)
        return (applied.definitions, applied.report)
    }

    /// Returns the definitions with the changed service in the place of the given one, which is the first
    /// service of the definitions with its name. No other service changes, also not one with the same name or
    /// the same identifier.
    private func replacing(_ service: Service, with changed: Service) -> Definitions {
        var services = services
        if let place = services.firstIndex(of: service) {
            services[place] = changed
        }
        return Definitions(services: services, plans: plans, twists: twists, settings: settings)
    }
}

/// What applying a plan to definitions gives: the definitions with the plan applied, the report of that, and
/// the settings that the items of the plan gave to services.
struct AppliedPlan: Hashable, Sendable {
    /// The definitions with the plan applied.
    let definitions: Definitions

    /// What applying the plan did.
    let report: PlanApplyReport

    /// The settings that each item that was not skipped gave to its service, in the order of the items.
    let given: [ServicePick]
}

extension Service {
    /// Returns a copy of the service with another response mode, delay, and default scenario, which are the
    /// settings that a plan gives to a service. Every other attribute of the copy is that of this service.
    func with(responseMode: ResponseMode, delayMillis: Int, defaultScenarioID: ScenarioID?) -> Service {
        Service(
            id: id,
            name: name,
            mockURL: mockURL,
            description: description,
            realURLs: realURLs,
            defaultRealURLIndex: defaultRealURLIndex,
            responseMode: responseMode,
            delayMillis: delayMillis,
            tags: tags,
            scenarios: scenarios,
            defaultScenarioID: defaultScenarioID,
            errorScenarioID: errorScenarioID,
            requestRules: requestRules,
            requestRulesEnabled: requestRulesEnabled,
            inspectorName: inspectorName,
            responseSchema: responseSchema,
            responseSchemaEnabled: responseSchemaEnabled
        )
    }
}
