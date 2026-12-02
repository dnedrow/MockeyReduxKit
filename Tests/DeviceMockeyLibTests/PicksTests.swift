@testable import DeviceMockeyLib
import Testing

/// The picks of a store as a value: what adding a pick keeps, and what it replaces.
struct PicksTests {
    private let customers: ServiceID
    private let orders: ServiceID
    private let gold: ScenarioID
    private let silver: ScenarioID

    init() throws {
        customers = try .named("svc-Customers")
        orders = try .named("svc-Orders")
        gold = try .named("scn-gold")
        silver = try .named("scn-silver")
    }

    @Test func picksToWhichNothingWasAddedHoldNothing() {
        #expect(Picks().isEmpty)
        #expect(Picks().settings.isEmpty)
        #expect(Picks.empty == Picks())
    }

    @Test func settingsThatStateNothingAddNothing() {
        var picks = Picks()

        picks.add(PickedSettings(), for: customers)

        #expect(PickedSettings().isEmpty)
        #expect(picks.isEmpty)
    }

    @Test func aPickIsHeldUnderTheIdentifierOfItsService() {
        var picks = Picks()

        picks.add(PickedSettings(delayMillis: 500), for: customers)

        #expect(picks.isEmpty == false)
        #expect(picks.settings == [customers: PickedSettings(delayMillis: 500)])
    }

    @Test func aLaterPickOfTheSameSettingCounts() {
        var picks = Picks()
        picks.add(PickedSettings(delayMillis: 500), for: customers)
        picks.add(PickedSettings(defaultScenarioID: gold), for: customers)

        picks.add(PickedSettings(delayMillis: 0), for: customers)
        picks.add(PickedSettings(defaultScenarioID: silver), for: customers)

        #expect(picks.settings == [customers: PickedSettings(defaultScenarioID: silver, delayMillis: 0)])
    }

    @Test func aPickOfAnotherSettingIsAdded() {
        var picks = Picks()
        picks.add(PickedSettings(defaultScenarioID: gold), for: customers)

        picks.add(PickedSettings(responseMode: .static), for: customers)
        picks.add(PickedSettings(delayMillis: 500), for: customers)

        let all = PickedSettings(defaultScenarioID: gold, responseMode: .static, delayMillis: 500)
        #expect(picks.settings == [customers: all])
    }

    @Test func aPickForAnotherServiceIsAdded() {
        var picks = Picks()
        picks.add(PickedSettings(defaultScenarioID: gold), for: customers)

        picks.add(PickedSettings(delayMillis: 500), for: orders)

        #expect(picks.settings == [
            customers: PickedSettings(defaultScenarioID: gold),
            orders: PickedSettings(delayMillis: 500)
        ])
    }

    @Test func aPickOfSeveralSettingsReplacesThoseSettingsOnly() {
        var picks = Picks()
        picks.add(PickedSettings(defaultScenarioID: gold, responseMode: .proxy, delayMillis: 500), for: customers)

        picks.add(PickedSettings(responseMode: .dynamic, delayMillis: 70), for: customers)

        let merged = PickedSettings(defaultScenarioID: gold, responseMode: .dynamic, delayMillis: 70)
        #expect(picks.settings == [customers: merged])
    }

    @Test func picksThatAreAddedInOrderCountAsTheLastOfThemStatesThem() {
        var picks = Picks()

        picks.add([
            ServicePick(service: customers, settings: PickedSettings(responseMode: .static, delayMillis: 100)),
            ServicePick(service: orders, settings: PickedSettings(delayMillis: 40)),
            ServicePick(service: customers, settings: PickedSettings(responseMode: .dynamic, delayMillis: 300))
        ])

        #expect(picks.settings == [
            customers: PickedSettings(responseMode: .dynamic, delayMillis: 300),
            orders: PickedSettings(delayMillis: 40)
        ])
    }

    @Test func picksAreEqualWhateverTheOrderInWhichTheyWereAdded() {
        var first = Picks()
        first.add(PickedSettings(delayMillis: 500), for: customers)
        first.add(PickedSettings(responseMode: .static), for: orders)
        var second = Picks()
        second.add(PickedSettings(responseMode: .static), for: orders)
        second.add(PickedSettings(delayMillis: 500), for: customers)

        #expect(first == second)
    }
}
