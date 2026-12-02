#if os(iOS)
import DeviceMockeyLib
import SwiftUI

/// The screens of the package for a definition store: three tabs that show the services, the plans, and the
/// picks of the store.
///
/// On the Services tab, a person picks the response mode, the default scenario, and the delay of a service.
/// On the Plans tab, a person applies or picks a plan. The Picks tab lists what is picked, and it takes all
/// picks back. The view changes the store in no other way, and showing it changes nothing.
///
/// Create the view for the store that the engine of the app uses, and present it over the content of the
/// app, such as in a sheet. The first screen of each tab then has a Done button that closes the view:
///
/// ```swift
/// struct DebugMenu: View {
///     let store: DefinitionStore
///     @State private var showsMockey = false
///
///     var body: some View {
///         Button("Mock Services") {
///             showsMockey = true
///         }
///         .sheet(isPresented: $showsMockey) {
///             MockeyView(store: store)
///         }
///     }
/// }
/// ```
///
/// The view can also be a part of the content of the app, such as the content of a tab. It has no Done button
/// then, and it brings its own tab bar with it. The view has navigation stacks of its own, so it cannot be
/// pushed onto a navigation stack of the app: a link that has the view as its destination shows nothing.
///
/// A store sends no notification of a change, so the screens show the store as they last read it. They read
/// it when the view appears, when a tab is selected, when the app becomes active again, when a person pulls
/// down on a list, and after every pick, plan, and reset of their own. A change that the app makes in code
/// shows after the next of those readings.
///
/// The view keeps the store that it was created for. A view that is created again at the same place with
/// another store still shows the first one. To show another store, give the view an identity of that store:
///
/// ```swift
/// MockeyView(store: store)
///     .id(ObjectIdentifier(store))
/// ```
///
/// The texts of the screens are in English, whatever the language of the app is, and the content of each
/// screen lays out from left to right. The bars of the system, such as the tab bar and the navigation bar,
/// follow the direction of the app. The look of the screens is their own: the controls have the tint of the
/// package and not the accent color of the app, and they have Liquid Glass on iOS 26 and later.
public struct MockeyView: View {
    @State private var model: ScreenModel
    @State private var router = Router()
    @Environment(\.isPresented) private var isPresented
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.style) private var style

    /// Creates the view for a definition store.
    ///
    /// - Parameter store: The store whose definitions and picks the screens show, and for which they pick.
    ///   It seeds the state of the view once: a later value does not change which store the view shows.
    public init(store: DefinitionStore) {
        model = ScreenModel(store: store)
    }

    public var body: some View {
        TabView(selection: $router.selectedFlow) {
            Tab(Texts.servicesTab, systemImage: style.symbols.servicesFlow, value: Flow.services) {
                NavigationStack(path: $router.servicesPath) {
                    ServicesScreen()
                        .firstScreen(close: close)
                }
            }
            Tab(Texts.plansTab, systemImage: style.symbols.plansFlow, value: Flow.plans) {
                NavigationStack(path: $router.plansPath) {
                    PlansScreen()
                        .firstScreen(close: close)
                }
            }
            Tab(Texts.picksTab, systemImage: style.symbols.picksFlow, value: Flow.picks) {
                NavigationStack(path: $router.picksPath) {
                    PicksScreen()
                        .firstScreen(close: close)
                }
            }
            .badge(model.rows.picks.count)
        }
        .alert(Texts.alertTitle(for: model.failure), item: $model.failure) { _ in
            Button(Texts.acknowledge) {}
        } message: { failure in
            Text(failure.message)
        }
        .tint(style.tint)
        .environment(model)
        .environment(router)
        .environment(\.locale, Texts.locale)
        .task {
            await model.refresh()
        }
        .onChange(of: router.selectedFlow) {
            read()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                read()
            }
        }
        .onChange(of: model.reading) {
            router.prune(keeping: model.holds)
        }
    }

    /// The action of the Done button, or `nil` when the app shows the view as a part of its own content. The
    /// view reads it outside of its navigation stacks, so it closes the view and goes back by no screen.
    private var close: DismissAction? {
        isPresented ? dismiss : nil
    }

    /// Reads the store again, after something happened that the view reads the store for.
    private func read() {
        Task {
            await model.refresh()
        }
    }
}

extension View {
    /// Makes a screen the first screen of a flow: its stack shows every route, and the screen has the Done
    /// button when the view is presented.
    fileprivate func firstScreen(close: DismissAction?) -> some View {
        modifier(FirstScreenModifier(close: close))
    }
}

private struct FirstScreenModifier: ViewModifier {
    let close: DismissAction?

    func body(content: Content) -> some View {
        content
            .routeDestinations()
            .toolbar {
                if let close {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(Texts.done) {
                            close()
                        }
                    }
                }
            }
    }
}

#if DEBUG
/// Shows the view in a preview for a store of the preview data: in a sheet over a button, as an app presents
/// it, or as a part of the content.
struct MockeyPreview: View {
    private let definitions: Definitions
    private let picked: PreviewData.Picked
    private let isInSheet: Bool
    @State private var store: DefinitionStore?
    @State private var showsSheet = true

    /// Creates the preview.
    ///
    /// - Parameters:
    ///   - definitions: The definitions that the store of the preview holds.
    ///   - picked: What is picked in that store.
    ///   - isInSheet: Whether the view is presented in a sheet. Otherwise, it is the content of the preview.
    init(_ definitions: Definitions = PreviewData.definitions, picked: PreviewData.Picked = .settings, isInSheet: Bool = false) {
        self.definitions = definitions
        self.picked = picked
        self.isInSheet = isInSheet
    }

    var body: some View {
        // A stack is there before the store is, so the task that creates the store has a view to run for.
        ZStack {
            if let store {
                if isInSheet {
                    Button(Texts.showScreens) {
                        showsSheet = true
                    }
                    .sheet(isPresented: $showsSheet) {
                        MockeyView(store: store)
                    }
                } else {
                    MockeyView(store: store)
                }
            }
        }
        .task {
            store = await PreviewData.store(holding: definitions, picked: picked)
        }
    }
}

#Preview("View, presented in a sheet") {
    MockeyPreview(isInSheet: true)
}

#Preview("View, without a presentation") {
    MockeyPreview()
}

#Preview("View, store without definitions") {
    MockeyPreview(.empty, picked: .nothing, isInSheet: true)
}

#Preview("View, app with an accent color of its own") {
    MockeyPreview(isInSheet: true)
        .tint(Style.standard.colors.destructiveAction)
}
#endif
#endif
