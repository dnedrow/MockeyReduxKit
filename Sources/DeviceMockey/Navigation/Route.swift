#if os(iOS)
import DeviceMockeyLib

/// A screen that is pushed onto the navigation stack of a flow.
///
/// A route states the identifier of its service and not the service. The screen looks its service up in the
/// reading of the model, so it shows the service as the store states it now, and the route stays valid when
/// the service changes.
enum Route: Hashable, Sendable {
    /// The Service settings screen of the service with the identifier.
    case serviceSettings(ServiceID)

    /// The Scenarios screen of the service with the identifier.
    case scenarios(ServiceID)

    /// The identifier of the service that the screen of the route shows.
    var serviceID: ServiceID {
        switch self {
        case .serviceSettings(let id), .scenarios(let id): id
        }
    }
}
#endif
