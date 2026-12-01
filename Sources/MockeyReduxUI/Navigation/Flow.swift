#if os(iOS)
/// A flow of screens, which is one tab of the view.
///
/// The type is named after the flows of screens, because `Tab` is a type of SwiftUI. The cases are in the
/// order of the tabs.
enum Flow: Hashable, CaseIterable, Sendable {
    /// The Services screen, which leads to the Service settings screen and on to the Scenarios screen.
    case services

    /// The Plans screen.
    case plans

    /// The Reset picks screen, which leads to the Service settings screen of a service that has picks.
    case picks
}
#endif
