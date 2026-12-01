#if os(iOS)
import MockeyReduxLib
import MockeyReduxUI
import SwiftUI
import Testing

/// The code of the section "Showing the screens" of `README.md`, so that it compiles. When one of the two
/// changes, the other has to follow.
///
/// The file imports `MockeyReduxUI` as an app does and not as testable, so the code uses the public API of
/// the module only. No test draws a view: a test creates what the README creates.
@MainActor
struct ReadmeTests {
    @Test func showingTheScreens() throws {
        let store = try DefinitionStore()

        let menu = DebugMenu(store: store)

        #expect(menu.store === store)
    }

    @Test func theStoreOfTheView() throws {
        let store = try DefinitionStore()

        let screens = StoreScreens(store: store)

        #expect(screens.store === store)
    }
}

/// The view of the README that presents the screens. Its button is a button of the app, so its title is a
/// text of the app and no text of the screens.
private struct DebugMenu: View {
    let store: DefinitionStore
    @State private var showsMockey = false

    var body: some View {
        Button("Mock Services") {
            showsMockey = true
        }
        .sheet(isPresented: $showsMockey) {
            MockeyView(store: store)
        }
    }
}

/// The screens with an identity of their store, as the README shows them for an app that changes its store.
private struct StoreScreens: View {
    let store: DefinitionStore

    var body: some View {
        MockeyView(store: store)
            .id(ObjectIdentifier(store))
    }
}
#endif
