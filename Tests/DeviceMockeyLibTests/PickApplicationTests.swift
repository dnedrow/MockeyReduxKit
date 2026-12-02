@testable import DeviceMockeyLib
import Testing

/// The scenarios of "Picking a setting of a service" of the specification `service-picks`, and the scenario
/// "Several services with one identifier", for the function that applies picks to definitions. The case of
/// an update that changes only what it sets is that of `ServiceChangesTest` of Mockey Redux.
struct PickApplicationTests {
    private let customers: ServiceID
    private let orders: ServiceID

    init() throws {
        customers = try .named("svc-Customers")
        orders = try .named("svc-Orders")
    }

    /// Returns picks that hold the given settings for the given service, and nothing else.
    private func picks(_ settings: PickedSettings, for service: ServiceID) -> Picks {
        var picks = Picks()
        picks.add(settings, for: service)
        return picks
    }

    /// Returns the three services of the tests of plans, with `Customers` in the given mode.
    private func definitions(customersMode: ResponseMode) throws -> Definitions {
        try Definitions(services: [Planned.customers(mode: customersMode), Planned.orders(), Planned.billing()])
    }

    @Test func aDefaultScenarioIsPicked() throws {
        let stated = try definitions(customersMode: .static)

        let picked = try stated.applying(picks(PickedSettings(defaultScenarioID: .named("scn-gold")), for: customers))

        #expect(try picked.services.first == Planned.customers(mode: .static, delay: 250, defaultScenario: "gold"))
        #expect(stated.services.first?.defaultScenarioID?.rawValue == "scn-silver")
    }

    @Test func aResponseModeIsPicked() throws {
        let stated = try definitions(customersMode: .proxy)

        let picked = stated.applying(picks(PickedSettings(responseMode: .static), for: customers))

        #expect(try picked.services.first == Planned.customers(mode: .static, delay: 250, defaultScenario: "silver"))
    }

    @Test func aDelayIsPicked() throws {
        let stated = try definitions(customersMode: .static)

        let picked = stated.applying(picks(PickedSettings(delayMillis: 500), for: customers))

        #expect(try picked.services.first == Planned.customers(mode: .static, delay: 500, defaultScenario: "silver"))
    }

    @Test func allThreeSettingsOfAServiceArePicked() throws {
        let stated = try definitions(customersMode: .proxy)
        let all = try PickedSettings(defaultScenarioID: .named("scn-gold"), responseMode: .dynamic, delayMillis: 70)

        let picked = stated.applying(picks(all, for: customers))

        #expect(try picked.services.first == Planned.customers(mode: .dynamic, delay: 70, defaultScenario: "gold"))
    }

    @Test func aPickChangesNothingElseOfItsServiceAndNothingElseOfTheDefinitions() throws {
        let stated = try Sample.full()
        #expect(stated.settings.defaultPlanID != nil)
        #expect(stated.settings.enabledTwistID != nil)

        let picked = try stated.applying(picks(PickedSettings(delayMillis: 500), for: .named("svc-customers")))

        #expect(try picked.services.first == Sample.customers(delayMillis: 500))
        #expect(picked.services.first?.id == stated.services.first?.id)
        #expect(picked.services.first?.realURLs == stated.services.first?.realURLs)
        #expect(picked.services.first?.tags == stated.services.first?.tags)
        #expect(picked.services.first?.errorScenarioID == stated.services.first?.errorScenarioID)
        #expect(picked.services.first?.scenarios == stated.services.first?.scenarios)
        #expect(picked.services.last == stated.services.last)
        #expect(picked.services.count == stated.services.count)
        #expect(picked.plans == stated.plans)
        #expect(picked.twists == stated.twists)
        #expect(picked.settings == stated.settings)
    }

    @Test func anUpdateChangesOnlyWhatItSets() throws {
        let stated = try Planned.services()

        let picked = stated.applying(picks(PickedSettings(delayMillis: 250), for: orders))

        #expect(try picked.services == [Planned.customers(), Planned.orders(delay: 250), Planned.billing()])
    }

    @Test func ofSeveralServicesWithOneIdentifierTheFirstGetsThePick() throws {
        let shared = try ServiceID.named("svc-customers")
        let first = Service(id: shared, name: "Customers", mockURL: "customer/{id}", delayMillis: 250)
        let second = Service(id: shared, name: "Clients", mockURL: "client/{id}", delayMillis: 250)
        let stated = try Definitions(services: [Planned.orders(), first, second])

        let picked = stated.applying(picks(PickedSettings(delayMillis: 500), for: shared))

        #expect(picked.services.map(\.delayMillis) == [40, 500, 250])
        #expect(picked.services.last == second)
        #expect(stated.service(shared) == first)
    }

    @Test func aPickForAServiceThatTheDefinitionsDoNotHoldIsLeftOut() throws {
        let stated = try Planned.services()

        let picked = try stated.applying(picks(PickedSettings(delayMillis: 500), for: .named("svc-gone")))

        #expect(picked == stated)
        #expect(try stated.service(.named("svc-gone")) == nil)
    }

    @Test func aDefaultScenarioThatIsNoScenarioOfItsServiceIsLeftOutAndTheOtherSettingsCount() throws {
        let stated = try definitions(customersMode: .proxy)
        let foreign = try PickedSettings(defaultScenarioID: .named("scn-ok"), responseMode: .static, delayMillis: 500)
        #expect(try stated.services[1].hasScenario(.named("scn-ok")))
        #expect(try stated.services[0].hasScenario(.named("scn-ok")) == false)

        let picked = stated.applying(picks(foreign, for: customers))

        #expect(try picked.services.first == Planned.customers(mode: .static, delay: 500, defaultScenario: "silver"))
    }

    @Test func picksForSeveralServicesAreAllApplied() throws {
        var both = Picks()
        both.add(try PickedSettings(defaultScenarioID: .named("scn-gold")), for: customers)
        both.add(PickedSettings(delayMillis: 500), for: orders)

        let picked = try Planned.services().applying(both)

        #expect(try picked.services == [
            Planned.customers(defaultScenario: "gold"),
            Planned.orders(delay: 500),
            Planned.billing()
        ])
    }

    @Test func applyingNoPicksReturnsTheDefinitionsAsTheyAre() throws {
        #expect(try Sample.full().applying(Picks()) == Sample.full())
        #expect(Definitions.empty.applying(Picks.empty) == Definitions.empty)
    }
}
