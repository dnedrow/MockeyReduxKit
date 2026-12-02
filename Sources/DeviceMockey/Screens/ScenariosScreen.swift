#if os(iOS)
import DeviceMockeyLib
import SwiftUI

/// The Scenarios screen: every scenario of one service, in the order of the service.
///
/// Choosing a scenario picks it as the default scenario of the service, and the screen stays, so the person
/// sees the result of the pick. Choosing does not change the response mode of the service: a note says when
/// the default scenario answers, for a service that is not handled in static mode.
struct ScenariosScreen: View {
    let serviceID: ServiceID
    @Environment(ScreenModel.self) private var model

    var body: some View {
        Group {
            if let detail = model.rows.detail(of: serviceID) {
                ScenarioList(detail: detail)
            } else {
                GoneServiceView()
            }
        }
        .navigationTitle(Texts.scenariosTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The scenarios of a service, or the text that says that the service has none.
private struct ScenarioList: View {
    let detail: ServiceDetail
    @Environment(ScreenModel.self) private var model
    @Environment(\.style) private var style

    var body: some View {
        List {
            if detail.hasScenarios, detail.handledMode != .static {
                Section {
                    Note(Texts.defaultScenarioAnswersInStaticMode(serviceName: detail.name, mode: detail.handledMode))
                }
            }
            if detail.hasScenarios {
                Section {
                    ForEach(detail.scenarios) { row in
                        ScenarioButton(row: row, serviceID: detail.id)
                    }
                } header: {
                    DefinitionHeader(detail.name)
                }
            }
        }
        .overlay {
            if detail.hasScenarios == false {
                ContentUnavailableView(
                    Texts.noScenariosTitle,
                    systemImage: style.symbols.scenarios,
                    description: Text(Texts.hasNoScenario(serviceName: detail.name))
                )
            }
        }
        .refreshable {
            await model.refresh()
        }
    }
}

/// The row of a scenario: a button that picks the scenario as the default scenario of its service. A scenario
/// whose identifier an earlier scenario of the service has cannot be chosen.
private struct ScenarioButton: View {
    let row: ScenarioRow
    let serviceID: ServiceID
    @Environment(ScreenModel.self) private var model

    var body: some View {
        Button {
            Task {
                await model.pickDefaultScenario(row.id.definition, for: serviceID)
            }
        } label: {
            ScenarioRowContent(row: row)
        }
        .disabled(row.canBeChosen == false)
    }
}

/// What the row of a scenario shows: the name with its marks, the status code, the method restriction, the
/// delay, and what a request must contain for the scenario to answer in dynamic mode.
private struct ScenarioRowContent: View {
    let row: ScenarioRow

    var body: some View {
        RowLines {
            RowLines {
                MarkedName(row.name) {
                    if row.isDefault {
                        Mark(.defaultScenario)
                    }
                    if row.isPicked {
                        Mark(.picked)
                    }
                    if row.isError {
                        Mark(.errorScenario)
                    }
                }
                DetailLine {
                    StatusCodeText(row.statusCode)
                    if let method = row.methodRestriction {
                        Text(method)
                            .textRole(\.detail)
                    }
                    if row.hasDelay {
                        DelayText(milliseconds: row.delayMillis)
                    }
                }
                Text(Texts.criterion(row.criterion))
                    .textRole(\.detail)
            }
            .dimmedWhenUnavailable()
            if row.canBeChosen == false {
                Note(sharedIdentifierOf: .scenario)
            }
        }
    }
}

#if DEBUG
#Preview("Scenarios, static mode") {
    PreviewHost {
        ScenariosScreen(serviceID: PreviewData.customersID)
    }
}

#Preview("Scenarios, dynamic mode") {
    PreviewHost(picked: .settings) {
        ScenariosScreen(serviceID: PreviewData.customersID)
    }
}

#Preview("Scenarios, a plan changed the pick") {
    PreviewHost(picked: .settingsThatAPlanChanged) {
        ScenariosScreen(serviceID: PreviewData.customersID)
    }
}

#Preview("Scenarios, shared identifier") {
    PreviewHost(PreviewData.definitionsWithSharedIdentifiers) {
        ScenariosScreen(serviceID: PreviewData.customersID)
    }
}

#Preview("Scenarios, no scenarios") {
    PreviewHost {
        ScenariosScreen(serviceID: PreviewData.ordersID)
    }
}

#Preview("Scenarios, dark appearance") {
    PreviewHost(picked: .settings) {
        ScenariosScreen(serviceID: PreviewData.customersID)
    }
    .preferredColorScheme(.dark)
}

#Preview("Scenarios, largest text size") {
    PreviewHost(picked: .settings) {
        ScenariosScreen(serviceID: PreviewData.customersID)
    }
    .dynamicTypeSize(.accessibility5)
}
#endif
#endif
