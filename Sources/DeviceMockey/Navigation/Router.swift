#if os(iOS)
import DeviceMockeyLib
import Observation

/// Holds what the tabs and the navigation stacks of the view show: the selected flow, and one path of routes
/// for each flow.
///
/// The tab view takes its selection from the router, and the navigation stack of each flow takes its path
/// from it. A screen opens the next one with a link that carries a route, which the stack appends to the path
/// of its flow. The functions of the router are for navigation in code.
///
/// Each flow has a stored path of its own, so a change to the stack of one tab does not invalidate the stacks
/// of the other two.
@MainActor @Observable
final class Router {
    /// The flow whose tab is selected. The Services flow is selected at first.
    var selectedFlow = Flow.services

    /// The screens that are pushed onto the stack of the Services flow, the top one last.
    var servicesPath = [Route]()

    /// The screens that are pushed onto the stack of the Plans flow, the top one last.
    var plansPath = [Route]()

    /// The screens that are pushed onto the stack of the Picks flow, the top one last.
    var picksPath = [Route]()

    /// Returns the screens that are pushed onto the stack of the flow, the top one last.
    func path(of flow: Flow) -> [Route] {
        self[keyPath: Self.path(of: flow)]
    }

    /// Selects the tab of the flow, and pushes the screen of the route onto its stack.
    func show(_ route: Route, in flow: Flow) {
        if selectedFlow != flow {
            selectedFlow = flow
        }
        self[keyPath: Self.path(of: flow)].append(route)
    }

    /// Goes back by one screen on the stack of the flow. The first screen of a flow stays.
    func pop(in flow: Flow) {
        let path = Self.path(of: flow)
        guard self[keyPath: path].isEmpty == false else {
            return
        }
        self[keyPath: path].removeLast()
    }

    /// Goes back to the first screen of the flow.
    func popToRoot(_ flow: Flow) {
        let path = Self.path(of: flow)
        guard self[keyPath: path].isEmpty == false else {
            return
        }
        self[keyPath: path].removeAll()
    }

    /// Drops every screen whose service is gone, and every screen above such a screen.
    ///
    /// Each stack is cut at its first route whose service the definitions no longer hold. The screens below
    /// that route stay, and a stack without such a route stays as it is.
    ///
    /// - Parameter holds: Returns whether the current definitions hold a service with the identifier.
    func prune(keeping holds: (ServiceID) -> Bool) {
        for flow in Flow.allCases {
            let path = Self.path(of: flow)
            guard let gone = self[keyPath: path].firstIndex(where: { holds($0.serviceID) == false }) else {
                continue
            }
            self[keyPath: path].removeSubrange(gone...)
        }
    }

    private static func path(of flow: Flow) -> ReferenceWritableKeyPath<Router, [Route]> {
        switch flow {
        case .services: \.servicesPath
        case .plans: \.plansPath
        case .picks: \.picksPath
        }
    }
}
#endif
