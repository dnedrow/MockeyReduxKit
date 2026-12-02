#if os(iOS)
import MockeyReduxKit
import SwiftUI
import Testing

/// What an app has that imports `MockeyReduxKit` and no other module of the package, for the requirement "The
/// umbrella module gives an app the engine and the screens" of the specification `library-products`.
///
/// The imports of this file are the check. A file sees a type of another module only through its own imports,
/// so this file compiles for as long as the umbrella module re-exports `DeviceMockeyLib`, which has the
/// definition store and the engine, and `DeviceMockey`, which has the view of the screens. Import neither of
/// the two here: the file would then compile without the umbrella module, and it would hold nothing.
@MainActor
struct UmbrellaTests {
    /// The store and the engine of "Answering a request" of `README.md`, with the one import of this file.
    @Test func theImportGivesAnAppTheEngine() async throws {
        let store = try DefinitionStore()
        let engine = MockeyEngine(store: store)
        let url = try #require(URL(string: "https://api.example.com/customers/7"))

        let result = try await engine.handle(MockRequest(url: url))

        // The store holds no definitions, so no service matches the request.
        #expect(result.outcome == .noServiceMatched)
    }

    /// The scenario "App that imports the umbrella module".
    @Test func theImportGivesAnAppTheScreens() throws {
        let store = try DefinitionStore()

        let menu = DebugMenu(store: store)

        #expect(menu.store === store)
    }
}

/// The view of "Showing the screens" of `README.md`, as an app writes it with the one import of this file.
/// When the example changes, this view has to follow, as the one of `ReadmeTests.swift` does. Its button is a
/// button of the app, so its title is a text of the app and no text of the screens.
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
#endif
