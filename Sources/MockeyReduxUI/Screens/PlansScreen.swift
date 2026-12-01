#if os(iOS)
import MockeyReduxLib
import SwiftUI

/// The Plans screen: every plan of the current definitions, in the order of the definitions.
///
/// A plan opens to its items and to its two actions. Applying a plan is not remembered, and picking a plan
/// is. The screen says with a plan what the plan did when it was applied or picked last.
struct PlansScreen: View {
    @Environment(ScreenModel.self) private var model
    @Environment(\.style) private var style
    @State private var openPlans: Set<RowID<Plan>>

    /// Creates the screen.
    ///
    /// - Parameter openPlans: The plans that are open when the screen starts. They seed the state of the
    ///   screen once, which a preview uses. A later value does not change which plans are open.
    init(openPlans: Set<RowID<Plan>> = []) {
        _openPlans = State(initialValue: openPlans)
    }

    var body: some View {
        List {
            if model.rows.plans.isEmpty == false {
                Section {
                    ForEach(model.rows.plans) { plan in
                        PlanGroup(plan: plan, outcome: outcome(of: plan), isOpen: isOpen(plan.id))
                    }
                } footer: {
                    Text(Texts.plansExplanation)
                }
            }
        }
        .overlay {
            if model.hasRead, model.rows.plans.isEmpty {
                ContentUnavailableView(
                    Texts.noPlansTitle,
                    systemImage: style.symbols.plansFlow,
                    description: Text(Texts.noPlansDescription)
                )
            }
        }
        .navigationTitle(Texts.plansTitle)
        .refreshable {
            await model.refresh()
        }
    }

    /// Returns the outcome that the row of a plan shows: the one of the model, when it is the outcome of
    /// that plan. A plan whose identifier an earlier plan has was never applied, so it shows none.
    private func outcome(of plan: PlanRow) -> PlanOutcome? {
        guard plan.canBeUsed, let outcome = model.planOutcome, outcome.planID == plan.id.definition else {
            return nil
        }
        return outcome
    }

    /// Returns whether a plan is open, for its disclosure group.
    private func isOpen(_ plan: RowID<Plan>) -> Binding<Bool> {
        Binding {
            openPlans.contains(plan)
        } set: { isOpen in
            if isOpen {
                openPlans.insert(plan)
            } else {
                openPlans.remove(plan)
            }
        }
    }
}

/// A plan: its label, and below it the items, the two actions, and the outcome of the plan when it was
/// applied or picked last.
private struct PlanGroup: View {
    let plan: PlanRow
    let outcome: PlanOutcome?
    @Binding var isOpen: Bool

    var body: some View {
        DisclosureGroup(isExpanded: $isOpen) {
            if plan.items.isEmpty {
                Note(Texts.planHasNoItems)
            } else {
                ForEach(plan.items) { item in
                    PlanItemContent(item: item)
                }
            }
            PlanButtons(plan: plan)
            if let outcome {
                OutcomeView(isComplete: outcome.isComplete, title: outcome.title, detail: outcome.detail)
            }
        } label: {
            PlanLabel(plan: plan)
        }
    }
}

/// What the label of a plan shows: the name with the mark of the default plan, the description, the number
/// of items, and the tags. Assistive technologies read it as one element.
private struct PlanLabel: View {
    let plan: PlanRow

    var body: some View {
        RowLines {
            MarkedName(plan.name) {
                if plan.isDefault {
                    Mark(.defaultPlan)
                }
            }
            if let description = plan.description {
                Text(description)
                    .textRole(\.detail)
            }
            DetailLine {
                Text(Texts.items(plan.items.count))
                    .textRole(\.detail)
                if plan.tags.isEmpty == false {
                    TagsText(plan.tags)
                }
            }
            if plan.canBeUsed == false {
                Note(sharedIdentifierOf: .plan)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// What an item of a plan shows: the name of the service, and the response mode, the scenario name, and the
/// delay that the item gives to it. Assistive technologies read it as one sentence.
private struct PlanItemContent: View {
    let item: PlanItemRow

    var body: some View {
        RowLines {
            Text(item.serviceName)
                .textRole(\.name)
            DetailLine {
                ResponseModeLabel(item.responseMode)
                if let name = item.scenarioName {
                    DefaultScenarioLabel(name)
                }
                DelayText(milliseconds: item.delayMillis)
            }
            if item.scenarioName == nil {
                Note(Texts.defaultScenarioStays)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.spokenText)
    }
}

/// The two actions of a plan, side by side: picking it, which is the primary one, and applying it. A plan
/// whose identifier an earlier plan has can be neither picked nor applied.
private struct PlanButtons: View {
    let plan: PlanRow
    @Environment(ScreenModel.self) private var model

    var body: some View {
        ButtonRow {
            Button(Texts.pickPlan) {
                Task {
                    await model.pickPlan(plan.id.definition)
                }
            }
            .buttonRole(.primary)
            .accessibilityLabel(Texts.pick(planNamed: plan.name))
            Button(Texts.applyPlan) {
                Task {
                    await model.applyPlan(plan.id.definition)
                }
            }
            .buttonRole(.secondary)
            .accessibilityLabel(Texts.apply(planNamed: plan.name))
        }
        .disabled(plan.canBeUsed == false)
    }
}

#if DEBUG
#Preview("Plans") {
    PreviewHost {
        PlansScreen()
    }
}

#Preview("Plans, every plan is open") {
    PreviewHost {
        PlansScreen(openPlans: PreviewData.everyPlanRow)
    }
}

#Preview("Plans, a plan was applied") {
    PreviewHost(
        prepare: { await $0.applyPlan(PreviewData.goldPathID) },
        content: { PlansScreen(openPlans: [RowID(definition: PreviewData.goldPathID, position: 0)]) }
    )
}

#Preview("Plans, a plan was picked that names what is not there") {
    PreviewHost(
        prepare: { await $0.pickPlan(PreviewData.errorPathID) },
        content: { PlansScreen(openPlans: [RowID(definition: PreviewData.errorPathID, position: 0)]) }
    )
}

#Preview("Plans, shared identifier") {
    PreviewHost(PreviewData.definitionsWithSharedIdentifiers) {
        PlansScreen(openPlans: [RowID(definition: PreviewData.goldPathID, position: 1)])
    }
}

#Preview("Plans, no plans") {
    PreviewHost(PreviewData.definitionsWithoutPlans) {
        PlansScreen()
    }
}

#Preview("Plans, dark appearance") {
    PreviewHost(
        prepare: { await $0.pickPlan(PreviewData.errorPathID) },
        content: { PlansScreen(openPlans: PreviewData.everyPlanRow) }
    )
    .preferredColorScheme(.dark)
}

#Preview("Plans, largest text size") {
    PreviewHost(
        prepare: { await $0.pickPlan(PreviewData.errorPathID) },
        content: { PlansScreen(openPlans: PreviewData.everyPlanRow) }
    )
    .dynamicTypeSize(.accessibility5)
}
#endif
#endif
