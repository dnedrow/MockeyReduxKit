#if os(iOS)
import DeviceMockeyLib
import SwiftUI

/// The Service settings screen: one service, and the three settings of it that can be picked.
///
/// The screen looks its service up in the reading of the model, so it shows the service as the store states
/// it now. A setting is picked when the person changes it, and the screen holds no copy of a setting: it
/// shows what the model read from the store after the pick.
struct ServiceSettingsScreen: View {
    let serviceID: ServiceID
    @Environment(ScreenModel.self) private var model

    var body: some View {
        Group {
            if let detail = model.rows.detail(of: serviceID) {
                ServiceSettingsForm(detail: detail)
                    .id(detail.id)
            } else {
                GoneServiceView()
            }
        }
        .navigationTitle(Texts.serviceSettingsTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The form of a service. It keeps the editor of the delay, which lives as long as the screen.
private struct ServiceSettingsForm: View {
    let detail: ServiceDetail
    @Environment(ScreenModel.self) private var model
    @Environment(\.style) private var style
    @State private var editor: DelayEditor?
    @FocusState private var isTypingDelay: Bool

    var body: some View {
        Form {
            ServiceSection(detail: detail)
            if detail.realURLs.isEmpty == false {
                RealURLsSection(urls: detail.realURLs)
            }
            ResponseModeSection(detail: detail)
            DefaultScenarioSection(detail: detail)
            Section {
                if let editor {
                    DelayRows(editor: editor, isPicked: detail.delay.isPicked, isTyping: $isTypingDelay)
                }
                if let picked = detail.delay.pickedBeforeAPlan {
                    Note(Texts.picked(Texts.milliseconds(picked), planChanged: .delay))
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .refreshable {
            await model.refresh()
        }
        .toolbar {
            // A number pad has no key that ends the typing, so the bar offers an action that puts the
            // keyboard away while the field has the focus. It shows a symbol and not the word Done, which
            // closes the view on the first screen of a flow.
            if isTypingDelay {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Texts.hideKeyboard, systemImage: style.symbols.hideKeyboard) {
                        isTypingDelay = false
                    }
                }
            }
        }
        .onAppear {
            showDelay()
        }
        .onChange(of: detail.delay.value) { _, delay in
            editor?.take(serviceDelay: delay)
        }
        .onChange(of: isTypingDelay) { _, isTyping in
            if isTyping {
                editor?.beginTyping()
            } else {
                editor?.endTyping()
            }
        }
        .onDisappear {
            pickWaitingDelay()
        }
    }

    /// Creates the editor of the delay when the screen appears for the first time, and lets it show the delay
    /// of the service again when the screen appears again.
    private func showDelay() {
        guard let editor else {
            let serviceID = detail.id
            editor = DelayEditor(delay: detail.delay.value) { [model] delay in
                await model.pickDelay(milliseconds: delay, for: serviceID)
            }
            return
        }
        editor.take(serviceDelay: detail.delay.value)
        editor.endTyping()
    }

    /// Picks a delay that still waits for its pause, because the screen goes away.
    private func pickWaitingDelay() {
        guard let editor else {
            return
        }
        Task {
            await editor.pickWaitingDraft()
        }
    }
}

/// The service itself: its name, its description, its mock URL pattern, and its tags. What the service does
/// not have is left out.
private struct ServiceSection: View {
    let detail: ServiceDetail

    var body: some View {
        Section {
            RowLines {
                Text(detail.name)
                    .textRole(\.name)
                if let description = detail.description {
                    Text(description)
                        .textRole(\.detail)
                }
            }
            LabeledText(Texts.mockURLPattern, value: detail.mockURL, role: \.urlPattern)
            if detail.tags.isEmpty == false {
                LabeledText(Texts.tagsLabel, value: Texts.tags(detail.tags.words), role: \.tag)
            }
        }
    }
}

/// The real URLs of the service, with a mark on the default one.
private struct RealURLsSection: View {
    let urls: [RealURLRow]

    var body: some View {
        Section {
            ForEach(urls) { url in
                RealURLRowContent(url: url)
            }
        } header: {
            Text(Texts.realURLs)
        }
    }
}

private struct RealURLRowContent: View {
    let url: RealURLRow

    var body: some View {
        RowLines {
            Text(url.url)
                .textRole(\.urlPattern)
            if url.isDefault {
                Text(Texts.defaultRealURL)
                    .textRole(\.tag)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The response mode: a menu with the three modes, and the sentence that says how the service answers.
private struct ResponseModeSection: View {
    let detail: ServiceDetail
    @Environment(ScreenModel.self) private var model

    var body: some View {
        Section {
            LabeledValue {
                Picker(selection: mode) {
                    ForEach(ResponseMode.allCases, id: \.self) { mode in
                        Text(Texts.name(of: mode))
                            .tag(mode)
                    }
                } label: {
                    SettingLabel(Texts.responseMode, isPicked: detail.responseMode.isPicked)
                }
                .pickerStyle(.menu)
                .labelsHidden()
            } label: {
                // The menu states this label to assistive technologies itself.
                SettingLabel(Texts.responseMode, isPicked: detail.responseMode.isPicked)
                    .accessibilityHidden(true)
            }
            RowLines {
                ResponseModeLabel(detail.handledMode)
                Note(answer)
            }
            .accessibilityElement(children: .combine)
            if let picked = detail.responseMode.pickedBeforeAPlan {
                Note(Texts.picked(Texts.name(of: picked), planChanged: .responseMode))
            }
        }
    }

    /// Reads the mode from the reading of the model, and picks the mode that the person chooses.
    private var mode: Binding<ResponseMode> {
        Binding {
            detail.responseMode.value
        } set: { mode in
            let serviceID = detail.id
            Task {
                await model.pickResponseMode(mode, for: serviceID)
            }
        }
    }

    /// How the service answers. A service without scenarios is forwarded in every mode.
    private var answer: String {
        guard detail.hasScenarios else {
            return Texts.forwardedWithoutScenario(serviceName: detail.name)
        }
        return Texts.answer(in: detail.handledMode)
    }
}

/// The default scenario: a link to the Scenarios screen, or a text for a service without scenarios.
private struct DefaultScenarioSection: View {
    let detail: ServiceDetail

    var body: some View {
        Section {
            if let scenario = detail.defaultScenario {
                NavigationLink(value: detail.scenariosRoute) {
                    LabeledValue {
                        Text(scenario.value.name)
                            .textRole(\.value)
                    } label: {
                        SettingLabel(Texts.defaultScenario, isPicked: scenario.isPicked)
                    }
                }
                if let picked = scenario.pickedBeforeAPlan {
                    Note(Texts.picked(picked.name, planChanged: .defaultScenario))
                }
            } else {
                LabeledText(Texts.defaultScenario, value: Texts.noDefaultScenario)
            }
        }
    }
}

/// The delay: a field with a number pad and a stepper, both on the draft of the editor.
private struct DelayRows: View {
    @Bindable var editor: DelayEditor
    let isPicked: Bool
    let isTyping: FocusState<Bool>.Binding

    var body: some View {
        LabeledValue {
            ValueWithUnit(unit: Texts.millisecondsUnit) {
                TextField(Texts.delayInMilliseconds, text: $editor.text, prompt: Text(editor.prompt))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .focused(isTyping)
                    .accessibilityLabel(Texts.delayInMilliseconds)
            }
        } label: {
            SettingLabel(Texts.delay, isPicked: isPicked)
        }
        LabeledValue(alignment: .center) {
            Stepper(
                label: {
                    Text(Texts.steps(of: DelayEditor.step))
                },
                onIncrement: editor.canStepUp ? { editor.stepUp() } : nil,
                onDecrement: editor.canStepDown ? { editor.stepDown() } : nil
            )
            .labelsHidden()
        } label: {
            // The stepper states this label to assistive technologies itself.
            Text(Texts.steps(of: DelayEditor.step))
                .textRole(\.detail)
                .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview("Service settings") {
    PreviewHost {
        ServiceSettingsScreen(serviceID: PreviewData.customersID)
    }
}

#Preview("Service settings, name and pattern only") {
    PreviewHost {
        ServiceSettingsScreen(serviceID: PreviewData.loyaltyID)
    }
}

#Preview("Service settings, no scenarios") {
    PreviewHost {
        ServiceSettingsScreen(serviceID: PreviewData.ordersID)
    }
}

#Preview("Service settings, three picks") {
    PreviewHost(picked: .settings) {
        ServiceSettingsScreen(serviceID: PreviewData.customersID)
    }
}

#Preview("Service settings, a plan changed the picks") {
    PreviewHost(picked: .settingsThatAPlanChanged) {
        ServiceSettingsScreen(serviceID: PreviewData.customersID)
    }
}

#Preview("Service settings, dark appearance") {
    PreviewHost(picked: .settingsThatAPlanChanged) {
        ServiceSettingsScreen(serviceID: PreviewData.customersID)
    }
    .preferredColorScheme(.dark)
}

#Preview("Service settings, largest text size") {
    PreviewHost(picked: .settings) {
        ServiceSettingsScreen(serviceID: PreviewData.customersID)
    }
    .dynamicTypeSize(.accessibility5)
}
#endif
#endif
