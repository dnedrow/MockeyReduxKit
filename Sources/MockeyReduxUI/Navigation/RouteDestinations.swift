#if os(iOS)
import SwiftUI

extension View {
    /// Maps every route to its screen, for the navigation stack that the view is the first screen of.
    ///
    /// This is the one place that maps a route to a screen. The first screen of each stack has the modifier,
    /// so every stack can show every route: the Picks flow opens the Service settings screen of a service
    /// with the same route as the Services flow.
    ///
    /// It is also the one place that gives the content of a screen its layout direction: the first screen,
    /// which has the modifier, and every screen that a route shows.
    func routeDestinations() -> some View {
        leftToRightContent()
            .navigationDestination(for: Route.self) { route in
                Group {
                    switch route {
                    case .serviceSettings(let id):
                        ServiceSettingsScreen(serviceID: id)
                    case .scenarios(let id):
                        ScenariosScreen(serviceID: id)
                    }
                }
                .leftToRightContent()
            }
    }

    /// Lays the content of a screen out from left to right, as its English texts read.
    ///
    /// The direction is set on the content of each screen and not around a navigation stack. A screen that a
    /// stack pushes takes its direction from the stack and not from its first screen, so each screen is given
    /// the direction itself. The bars of the system are left to the direction of the app: a direction that is
    /// set around a stack reaches them only in part, and in an app that is written from right to left, a list
    /// that changes while it is pushed is then drawn mirrored.
    private func leftToRightContent() -> some View {
        environment(\.layoutDirection, .leftToRight)
    }
}
#endif
