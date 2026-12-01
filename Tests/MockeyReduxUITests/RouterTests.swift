#if os(iOS)
import MockeyReduxLib
@testable import MockeyReduxUI
import Testing

/// The router, for the requirements "Three tabs, one for each flow of screens", "Each tab keeps a navigation
/// stack of its own", and "A screen whose service is gone" of the specification `screen-navigation`.
@MainActor
struct RouterTests {
    private let router = Router()
    private let customers: ServiceID
    private let orders: ServiceID

    init() throws {
        customers = try Sample.customersID()
        orders = try Sample.ordersID()
    }

    // The flows

    @Test func theFlowsAreServicesPlansAndPicksInThatOrder() {
        #expect(Flow.allCases == [.services, .plans, .picks])
    }

    @Test func theServicesFlowIsSelectedAtFirstAndNoScreenIsPushed() {
        #expect(router.selectedFlow == .services)
        for flow in Flow.allCases {
            #expect(router.path(of: flow).isEmpty)
        }
    }

    // Navigation in code

    @Test func showingARouteSelectsItsFlowAndPushesTheScreen() {
        router.show(.serviceSettings(orders), in: .picks)

        #expect(router.selectedFlow == .picks)
        #expect(router.picksPath == [.serviceSettings(orders)])
        #expect(router.servicesPath.isEmpty)
        #expect(router.plansPath.isEmpty)
    }

    @Test func aSecondRouteIsPushedAboveTheFirst() {
        router.show(.serviceSettings(customers), in: .services)
        router.show(.scenarios(customers), in: .services)

        #expect(router.servicesPath == [.serviceSettings(customers), .scenarios(customers)])
    }

    @Test func goingBackDropsTheTopScreenOfItsFlowOnly() {
        router.show(.serviceSettings(customers), in: .services)
        router.show(.scenarios(customers), in: .services)
        router.show(.serviceSettings(orders), in: .picks)

        router.pop(in: .services)

        #expect(router.servicesPath == [.serviceSettings(customers)])
        #expect(router.picksPath == [.serviceSettings(orders)])

        router.pop(in: .services)

        #expect(router.servicesPath.isEmpty)
        #expect(router.picksPath == [.serviceSettings(orders)])
    }

    @Test func goingBackOnTheFirstScreenOfAFlowChangesNothing() {
        router.pop(in: .plans)

        #expect(router.plansPath.isEmpty)
        #expect(router.selectedFlow == .services)
    }

    @Test func goingBackToTheFirstScreenDropsEveryScreenOfItsFlowOnly() {
        router.show(.serviceSettings(customers), in: .services)
        router.show(.scenarios(customers), in: .services)
        router.show(.serviceSettings(orders), in: .picks)

        router.popToRoot(.services)

        #expect(router.servicesPath.isEmpty)
        #expect(router.picksPath == [.serviceSettings(orders)])
    }

    // Each tab keeps a navigation stack of its own

    /// The scenario "A tab is left and selected again".
    @Test func aTabThatIsLeftAndSelectedAgainShowsTheScreenThatItShowed() {
        router.show(.serviceSettings(customers), in: .services)

        router.selectedFlow = .plans
        router.selectedFlow = .services

        #expect(router.servicesPath == [.serviceSettings(customers)])
    }

    // A screen whose service is gone

    /// The scenario "Service that an import removed".
    @Test func aStackIsCutAtTheScreenWhoseServiceIsGone() {
        router.show(.serviceSettings(customers), in: .services)
        router.show(.scenarios(customers), in: .services)

        router.prune { $0 != customers }

        #expect(router.servicesPath.isEmpty)
    }

    /// The scenario "Stack of another tab".
    @Test func theStackOfATabWhoseServicesAreStillHeldStays() {
        router.show(.serviceSettings(customers), in: .services)
        router.show(.serviceSettings(orders), in: .picks)

        router.prune { $0 == customers }

        #expect(router.picksPath.isEmpty)
        #expect(router.servicesPath == [.serviceSettings(customers)])
    }

    @Test func theScreensBelowTheOneWhoseServiceIsGoneStay() {
        router.show(.serviceSettings(customers), in: .services)
        router.show(.scenarios(customers), in: .services)
        router.show(.serviceSettings(orders), in: .services)

        router.prune { $0 == customers }

        #expect(router.servicesPath == [.serviceSettings(customers), .scenarios(customers)])
    }

    @Test func everyScreenAboveTheOneWhoseServiceIsGoneIsDroppedAsWell() {
        router.show(.serviceSettings(orders), in: .services)
        router.show(.serviceSettings(customers), in: .services)

        router.prune { $0 == customers }

        #expect(router.servicesPath.isEmpty)
    }

    @Test func pruningLeavesEveryStackWhoseServicesAreHeldAndTheSelectedFlow() {
        router.show(.serviceSettings(customers), in: .services)
        router.show(.serviceSettings(orders), in: .picks)

        router.prune { _ in true }

        #expect(router.servicesPath == [.serviceSettings(customers)])
        #expect(router.picksPath == [.serviceSettings(orders)])
        #expect(router.selectedFlow == .picks)
    }

    // The service of a route

    @Test func aRouteStatesTheIdentifierOfItsService() {
        #expect(Route.serviceSettings(customers).serviceID == customers)
        #expect(Route.scenarios(orders).serviceID == orders)
    }
}
#endif
