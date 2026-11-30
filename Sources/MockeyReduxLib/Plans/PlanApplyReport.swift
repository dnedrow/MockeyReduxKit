/// What applying a plan did: the plan, the items that were skipped, and the scenario names that named no
/// scenario.
///
/// A plan refers to its services and to their scenarios by name, so it can name ones that the definitions do
/// not hold. Such a name keeps nothing else of the plan from being applied, and the report says what it was.
/// The report of a plan of which everything was applied names no item and no scenario name.
public struct PlanApplyReport: Hashable, Sendable {
    /// The plan that was applied.
    public let plan: Plan

    /// The items that were skipped, because no service has the name that the item states. They are in the
    /// order of the plan.
    public let skippedItems: [PlanItem]

    /// The scenario names that named no scenario of the service of their item, in the order of the plan. Such
    /// a service got the response mode and the delay of its item, and it kept its default scenario.
    public let unresolvedScenarios: [UnresolvedScenario]
}

/// A scenario name of a plan item that names no scenario of the service of that item.
public struct UnresolvedScenario: Hashable, Sendable {
    /// The name of the service, as the service has it.
    public let serviceName: String

    /// The name of the scenario, as the plan item has it.
    public let scenarioName: String
}
