#if os(iOS)
import DeviceMockeyLib
import SwiftUI

/// The Reset picks screen: every service that has a pick, with the settings that are picked for it, and the
/// action that takes all picks back.
///
/// A service opens its Service settings screen. The screen shows the value that was picked for a setting,
/// because that is what is remembered, and it says where a plan changed the setting since.
struct PicksScreen: View {
    @Environment(ScreenModel.self) private var model
    @Environment(\.style) private var style

    var body: some View {
        List {
            if model.rows.picks.isEmpty == false {
                Section {
                    ForEach(model.rows.picks) { pick in
                        NavigationLink(value: pick.route) {
                            PickRowContent(pick: pick)
                        }
                    }
                }
                Section {
                    ResetButton()
                } footer: {
                    Text(Texts.picksExplanation)
                }
            }
        }
        .overlay {
            if model.hasRead, model.rows.picks.isEmpty {
                ContentUnavailableView(
                    Texts.nothingPickedTitle,
                    systemImage: style.symbols.picksFlow,
                    description: Text(Texts.nothingPickedDescription)
                )
            }
        }
        .navigationTitle(Texts.picksTitle)
        .refreshable {
            await model.refresh()
        }
    }
}

/// What the row of a service with picks shows: the name of the service, and each picked setting with the
/// value that was picked. Assistive technologies read it as one element.
private struct PickRowContent: View {
    let pick: PickRow

    var body: some View {
        RowLines {
            Text(pick.serviceName)
                .textRole(\.name)
            ForEach(pick.settings) { setting in
                PickedSettingLines(setting: setting)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A picked setting: its name and the value that was picked, and a note where a plan changed the setting
/// since.
private struct PickedSettingLines: View {
    let setting: PickedSettingRow

    var body: some View {
        LabeledValue {
            switch setting.value {
            case .defaultScenario(let name):
                Text(name)
                    .textRole(\.detail)
            case .responseMode(let mode):
                ResponseModeLabel(mode)
            case .delay(let milliseconds):
                DelayText(milliseconds: milliseconds)
            }
        } label: {
            Text(Texts.name(of: setting.id))
                .textRole(\.detail)
        }
        if setting.planChangedSince {
            Note(Texts.planChanged(setting.id))
        }
    }
}

/// The action that takes all picks back, after the person confirmed it.
private struct ResetButton: View {
    @Environment(ScreenModel.self) private var model
    @State private var isConfirming = false

    var body: some View {
        Button(Texts.resetAllPicks, role: .destructive) {
            isConfirming = true
        }
        .buttonRole(.destructive)
        .confirmationDialog(Texts.resetConfirmationTitle, isPresented: $isConfirming, titleVisibility: .visible) {
            Button(Texts.resetAllPicks, role: .destructive) {
                Task {
                    await model.resetPicks()
                }
            }
            Button(Texts.cancel, role: .cancel) {}
        } message: {
            Text(Texts.resetConfirmationMessage)
        }
    }
}

#if DEBUG
#Preview("Picks") {
    PreviewHost(picked: .settings) {
        PicksScreen()
    }
}

#Preview("Picks, a plan changed the picked values") {
    PreviewHost(picked: .settingsThatAPlanChanged) {
        PicksScreen()
    }
}

#Preview("Picks, nothing is picked") {
    PreviewHost {
        PicksScreen()
    }
}

#Preview("Picks, dark appearance") {
    PreviewHost(picked: .settingsThatAPlanChanged) {
        PicksScreen()
    }
    .preferredColorScheme(.dark)
}

#Preview("Picks, largest text size") {
    PreviewHost(picked: .settingsThatAPlanChanged) {
        PicksScreen()
    }
    .dynamicTypeSize(.accessibility5)
}
#endif
#endif
