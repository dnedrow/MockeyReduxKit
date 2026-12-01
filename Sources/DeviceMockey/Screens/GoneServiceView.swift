#if os(iOS)
import SwiftUI

/// What a screen of a service shows when the current definitions no longer hold the service.
///
/// The view drops such a screen from its stack after the reading that states so. The text says why the
/// screen goes away, and it is there for a screen that has not gone away yet.
struct GoneServiceView: View {
    @Environment(\.style) private var style

    var body: some View {
        ContentUnavailableView(
            Texts.serviceIsGoneTitle,
            systemImage: style.symbols.servicesFlow,
            description: Text(Texts.serviceIsGoneDescription)
        )
    }
}
#endif
