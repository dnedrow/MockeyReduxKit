import DeviceMockeyLib
import Testing

/// The lookups that a caller reads from outside the module: the service with an identifier, the default plan,
/// and the default scenario, the error scenario, and the handled mode of a service. They state what "The
/// default scenario of a service", "Error scenario designations that name nothing", and "The mode in which a
/// service is handled" of the specification `scenario-responses` and "Default plan" of `service-plans`
/// define. The file imports the module as an app does, so it compiles only while the lookups are public.
struct PublicLookupTests {
    private let silver: Scenario
    private let gold: Scenario

    init() throws {
        silver = try Mock.scenario("silver")
        gold = try Mock.scenario("gold")
    }

    // The service with an identifier

    @Test func theServiceWithAnIdentifierIsFound() throws {
        let orders = try Planned.orders()

        #expect(try Planned.services().service(orders.id) == orders)
    }

    @Test func noServiceIsFoundForAnIdentifierThatNoServiceHas() throws {
        #expect(try Planned.services().service(.named("svc-gone")) == nil)
        #expect(try Definitions.empty.service(.named("svc-Customers")) == nil)
    }

    @Test func ofSeveralServicesWithOneIdentifierTheFirstIsFound() throws {
        let first = try Mock.service("Customers", mockURL: "customer/{id}")
        let second = Service(id: first.id, name: "Customers copy", mockURL: "customers")
        let definitions = try Definitions(services: [Planned.orders(), first, second])

        #expect(definitions.service(first.id) == first)
    }

    // The default plan

    @Test func theDefaultPlanIsThePlanThatTheSettingsDesignate() throws {
        #expect(try Picking.definitions(defaultPlan: "plan-error").defaultPlan == Picking.errorPath())
    }

    @Test func thereIsNoDefaultPlanUnlessTheSettingsDesignateAPlanThatTheDefinitionsHold() throws {
        #expect(try Picking.definitions(defaultPlan: nil).defaultPlan == nil)
        #expect(try Picking.definitions(defaultPlan: "plan-gone").defaultPlan == nil)
    }

    // The default scenario of a service

    @Test func theDefaultScenarioIsTheOneThatTheServiceDesignates() throws {
        let service = try Mock.service("Customers", scenarios: [silver, gold], defaultScenario: "gold")

        #expect(service.defaultScenario == gold)
    }

    @Test func theFirstScenarioIsTheDefaultScenarioOfAServiceThatDesignatesNoneOfItsScenarios() throws {
        let withoutADesignation = try Mock.service("Customers", scenarios: [silver, gold])
        let withADesignationThatNamesNothing = try Mock.service(
            "Customers",
            scenarios: [silver, gold],
            defaultScenario: "gone"
        )

        #expect(withoutADesignation.defaultScenario == silver)
        #expect(withADesignationThatNamesNothing.defaultScenario == silver)
    }

    @Test func aServiceWithoutScenariosHasNoDefaultScenario() throws {
        #expect(try Mock.service("Customers", defaultScenario: "gold").defaultScenario == nil)
    }

    // The error scenario of a service

    @Test func theErrorScenarioIsTheOneThatTheServiceDesignates() throws {
        let service = try Mock.service("Customers", scenarios: [silver, gold], errorScenario: "gold")

        #expect(service.errorScenario == gold)
    }

    @Test func aServiceHasNoErrorScenarioUnlessItDesignatesOneOfItsOwnScenarios() throws {
        let withoutADesignation = try Mock.service("Customers", scenarios: [silver, gold])
        let withAScenarioOfAnotherService = try Mock.service("Customers", scenarios: [silver, gold], errorScenario: "ok")
        let withoutScenarios = try Mock.service("Customers", errorScenario: "gold")

        #expect(withoutADesignation.errorScenario == nil)
        #expect(withAScenarioOfAnotherService.errorScenario == nil)
        #expect(withoutScenarios.errorScenario == nil)
    }

    // The mode in which a service is handled

    @Test(arguments: ResponseMode.allCases)
    func aServiceWithAScenarioIsHandledInItsResponseMode(mode: ResponseMode) throws {
        #expect(try Mock.service("Customers", mode: mode, scenarios: [silver]).effectiveResponseMode == mode)
    }

    @Test(arguments: ResponseMode.allCases)
    func aServiceWithoutScenariosIsHandledInProxyModeWhateverItsResponseModeIs(mode: ResponseMode) throws {
        #expect(try Mock.service("Customers", mode: mode).effectiveResponseMode == .proxy)
    }
}
