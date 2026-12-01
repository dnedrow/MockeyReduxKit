#if os(iOS)
import MockeyReduxLib
import SwiftUI

/// The Services screen: every service of the current definitions, in the order of the definitions, which the
/// person can search.
///
/// A service opens its Service settings screen. Of several services with one identifier, only the first one
/// does, because the store finds a service by its identifier and takes the first.
struct ServicesScreen: View {
    @Environment(ScreenModel.self) private var model
    @Environment(\.style) private var style
    @State private var searchText: String
    @State private var listed = [ServiceRow]()

    /// Creates the screen.
    ///
    /// - Parameter searchText: The search text that the screen starts with. It seeds the state of the screen
    ///   once, which a preview uses. A later value does not change the search text.
    init(searchText: String = "") {
        _searchText = State(initialValue: searchText)
    }

    var body: some View {
        List(listed) { row in
            ServiceListRow(row: row)
        }
        .overlay {
            if model.hasRead, model.rows.services.isEmpty {
                ContentUnavailableView(
                    Texts.noServicesTitle,
                    systemImage: style.symbols.servicesFlow,
                    description: Text(Texts.noServicesDescription)
                )
            } else if listed.isEmpty, let term = ServiceSearch.term(of: searchText) {
                ContentUnavailableView.search(text: term)
            }
        }
        .navigationTitle(Texts.servicesTitle)
        .searchable(text: $searchText, prompt: Texts.searchPrompt)
        .refreshable {
            await model.refresh()
        }
        .onChange(of: model.rows.services, initial: true) {
            list()
        }
        .onChange(of: searchText) {
            list()
        }
    }

    /// Lists the services that match the search text. The screen filters when the search text changes and
    /// when the model reads the store, and not in its `body`.
    private func list() {
        listed = ServiceSearch.rows(model.rows.services, matching: searchText)
    }
}

/// The row of a service: a link to the Service settings screen, or the service alone when an earlier service
/// has its identifier.
private struct ServiceListRow: View {
    let row: ServiceRow

    var body: some View {
        if let route = row.route {
            NavigationLink(value: route) {
                ServiceRowContent(row: row)
            }
        } else {
            ServiceRowContent(row: row)
        }
    }
}

/// What the row of a service shows. Assistive technologies read it as one element.
private struct ServiceRowContent: View {
    let row: ServiceRow

    var body: some View {
        RowLines {
            MarkedName(row.name) {
                if row.hasPicks {
                    Mark(.hasPicks)
                }
            }
            Text(row.mockURL)
                .textRole(\.urlPattern)
            DetailLine {
                ResponseModeLabel(row.mode)
                if let name = row.defaultScenarioName {
                    DefaultScenarioLabel(name)
                }
                if row.hasDelay {
                    DelayText(milliseconds: row.delayMillis)
                }
            }
            if row.id.isFirst == false {
                Note(sharedIdentifierOf: .service)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spokenText)
    }
}

#if DEBUG
#Preview("Services") {
    PreviewHost {
        ServicesScreen()
    }
}

#Preview("Services, nothing matches") {
    PreviewHost {
        ServicesScreen(searchText: " shipping ")
    }
}

#Preview("Services, no definitions") {
    PreviewHost(.empty) {
        ServicesScreen()
    }
}

#Preview("Services with picks") {
    PreviewHost(picked: .settings) {
        ServicesScreen()
    }
}

#Preview("Services, dark appearance") {
    PreviewHost(picked: .settings) {
        ServicesScreen()
    }
    .preferredColorScheme(.dark)
}

#Preview("Services, largest text size") {
    PreviewHost(picked: .settings) {
        ServicesScreen()
    }
    .dynamicTypeSize(.accessibility5)
}

#Preview("Services, shared identifier") {
    PreviewHost(PreviewData.definitionsWithSharedIdentifiers) {
        ServicesScreen()
    }
}
#endif
#endif
