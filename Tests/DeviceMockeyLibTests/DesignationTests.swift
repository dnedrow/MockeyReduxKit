@testable import DeviceMockeyLib
import Testing

/// What the designations of definitions mean: the scenarios of "The default scenario of a service" and "Error
/// scenario designations that name nothing" of the specification `scenario-responses`, and the cases of
/// `DesignationsTest` of Mockey Redux.
struct DesignationTests {
    private let silver: Scenario
    private let gold: Scenario

    init() throws {
        silver = try Mock.scenario("silver")
        gold = try Mock.scenario("gold")
    }

    @Test func theDefaultScenarioIsTheDesignatedOne() throws {
        let service = try Mock.service("Customers", scenarios: [silver, gold], defaultScenario: "gold")

        #expect(service.defaultScenario == gold)
        #expect(ScenarioAnswer.inStaticMode(of: service) == .scenarioServed(gold))
    }

    @Test func theFirstScenarioStandsInForADesignationThatIsMissing() throws {
        let service = try Mock.service("Customers", scenarios: [silver, gold])

        #expect(service.defaultScenario == silver)
        #expect(ScenarioAnswer.inStaticMode(of: service) == .scenarioServed(silver))
    }

    @Test func theFirstScenarioStandsInForADesignationThatNamesNoneOfTheScenarios() throws {
        let service = try Mock.service("Customers", scenarios: [silver, gold], defaultScenario: "gone")

        #expect(service.defaultScenarioID?.rawValue == "scn-gone")
        #expect(service.defaultScenario == silver)
        #expect(ScenarioAnswer.inStaticMode(of: service) == .scenarioServed(silver))
    }

    @Test func aServiceWithoutScenariosHasNoDefaultScenario() throws {
        let service = try Mock.service("Customers", defaultScenario: "gold")

        #expect(service.defaultScenario == nil)
        #expect(ScenarioAnswer.inStaticMode(of: service) == nil)
    }

    @Test(arguments: [ResponseMode.proxy, .static, .dynamic])
    func aServiceWithoutScenariosIsHandledInProxyModeWhateverItsResponseModeIs(mode: ResponseMode) throws {
        #expect(try Mock.service("Customers", mode: mode).effectiveResponseMode == .proxy)
    }

    @Test(arguments: [ResponseMode.proxy, .static, .dynamic])
    func aServiceWithAScenarioIsHandledInItsResponseMode(mode: ResponseMode) throws {
        #expect(try Mock.service("Customers", mode: mode, scenarios: [silver]).effectiveResponseMode == mode)
    }

    @Test func theErrorScenarioIsTheDesignatedOne() throws {
        let service = try Mock.service("Customers", scenarios: [silver, gold], errorScenario: "gold")

        #expect(service.errorScenario == gold)
    }

    @Test func aServiceHasNoErrorScenarioUnlessItDesignatesOneOfItsScenarios() throws {
        #expect(try Mock.service("Customers", scenarios: [silver, gold]).errorScenario == nil)
        #expect(try Mock.service("Customers", scenarios: [silver, gold], errorScenario: "gone").errorScenario == nil)
        #expect(try Mock.service("Customers", errorScenario: "gold").errorScenario == nil)
    }

    @Test func theUniversalErrorScenarioIsTheOneThatTheSettingsDesignate() throws {
        let customers = try Mock.service("Customers", scenarios: [silver, gold])
        let orders = try Mock.service("Orders", scenarios: [Mock.scenario("ok")])
        let settings = Settings(universalErrorScenario: ScenarioReference(serviceID: customers.id, scenarioID: gold.id))
        let definitions = Definitions(services: [orders, customers], settings: settings)

        #expect(definitions.universalErrorScenario == gold)
        #expect(definitions.errorScenario(for: orders) == gold)
        #expect(definitions.errorScenario(for: customers) == gold)
    }

    @Test func thereIsNoUniversalErrorScenarioUnlessTheSettingsDesignateAScenarioThatExists() throws {
        let customers = try Mock.service("Customers", scenarios: [silver])
        let noSuchService = try ScenarioReference(serviceID: .named("svc-gone"), scenarioID: silver.id)
        let noSuchScenario = ScenarioReference(serviceID: customers.id, scenarioID: gold.id)

        #expect(Definitions(services: [customers]).universalErrorScenario == nil)
        for reference in [noSuchService, noSuchScenario] {
            let settings = Settings(universalErrorScenario: reference)
            #expect(Definitions(services: [customers], settings: settings).universalErrorScenario == nil)
        }
    }

    @Test func theErrorScenarioOfAServiceComesBeforeTheUniversalErrorScenario() throws {
        let customers = try Mock.service("Customers", scenarios: [silver, gold], errorScenario: "silver")
        let settings = Settings(universalErrorScenario: ScenarioReference(serviceID: customers.id, scenarioID: gold.id))

        #expect(Definitions(services: [customers], settings: settings).errorScenario(for: customers) == silver)
    }

    @Test func aDesignationOfAServiceThatNamesNothingIsPassedOverForTheUniversalErrorScenario() throws {
        let customers = try Mock.service("Customers", scenarios: [silver, gold], errorScenario: "gone")
        let settings = Settings(universalErrorScenario: ScenarioReference(serviceID: customers.id, scenarioID: gold.id))

        #expect(Definitions(services: [customers], settings: settings).errorScenario(for: customers) == gold)
    }

    @Test func withoutADesignationNoErrorScenarioAnswersForAService() throws {
        let customers = try Mock.service("Customers", scenarios: [silver, gold])

        #expect(Definitions(services: [customers]).errorScenario(for: customers) == nil)
    }
}
