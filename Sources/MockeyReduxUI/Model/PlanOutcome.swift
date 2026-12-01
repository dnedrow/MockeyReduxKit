#if os(iOS)
import MockeyReduxLib

/// What the plan did that was applied or picked last on the Plans screen: whether it was applied or picked,
/// and the report of the engine.
struct PlanOutcome: Hashable, Sendable {
    /// What was done with a plan.
    enum Kind: Hashable, Sendable {
        /// The plan was applied, so nothing of it is remembered.
        case applied

        /// The plan was picked, so the settings of its items are remembered.
        case picked
    }

    /// Whether the plan was applied or picked.
    let kind: Kind

    /// What applying the plan did: the plan, the items that were skipped, and the scenario names that named
    /// no scenario.
    let report: PlanApplyReport

    /// The identifier of the plan.
    var planID: PlanID {
        report.plan.id
    }

    /// Whether everything of the plan was applied: no item was skipped, and every scenario name named a
    /// scenario.
    var isComplete: Bool {
        report.skippedItems.isEmpty && report.unresolvedScenarios.isEmpty
    }

    /// The sentence that says whether the plan was applied or picked.
    var title: String {
        switch kind {
        case .applied: Texts.planWasApplied
        case .picked: Texts.planWasPicked
        }
    }

    /// The sentences about the items of the plan: that every item was applied, or one sentence for each item
    /// that was skipped, followed by one for each scenario name that named no scenario. Both groups are in
    /// the order of the plan.
    var sentences: [String] {
        guard isComplete == false else {
            return [Texts.everyItemWasApplied]
        }
        let skipped = report.skippedItems.map { Texts.skippedItem(serviceName: $0.serviceName) }
        let unresolved = report.unresolvedScenarios.map {
            Texts.unresolvedScenario(scenarioName: $0.scenarioName, serviceName: $0.serviceName)
        }
        return skipped + unresolved
    }

    /// The sentences about the items of the plan as one text, each on a line of its own.
    var detail: String {
        sentences.joined(separator: "\n")
    }
}
#endif
