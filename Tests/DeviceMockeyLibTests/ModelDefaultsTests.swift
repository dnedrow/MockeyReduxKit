import DeviceMockeyLib
import Testing

/// The default values of the attributes that a definition is created without.
struct ModelDefaultsTests {
    @Test func aServiceWithOnlyItsRequiredAttributesHasTheDefaultValues() throws {
        let service = try Service(id: .named("svc-orders"), name: "Orders", mockURL: "orders")

        let spelledOut = try Service(
            id: .named("svc-orders"),
            name: "Orders",
            mockURL: "orders",
            description: nil,
            realURLs: [],
            defaultRealURLIndex: 0,
            responseMode: .proxy,
            delayMillis: 0,
            tags: .empty,
            scenarios: [],
            defaultScenarioID: nil,
            errorScenarioID: nil,
            requestRules: nil,
            requestRulesEnabled: false,
            inspectorName: nil,
            responseSchema: nil,
            responseSchemaEnabled: false
        )
        #expect(service == spelledOut)
    }

    @Test func aScenarioWithOnlyItsRequiredAttributesHasTheDefaultValues() throws {
        let scenario = try Scenario(id: .named("scn-error"), name: "error")

        let spelledOut = try Scenario(
            id: .named("scn-error"),
            name: "error",
            responseBody: "",
            statusCode: 200,
            headers: [],
            matchCriterion: .none,
            methodRestriction: nil,
            delayMillis: 0,
            tags: .empty
        )
        #expect(scenario == spelledOut)
    }

    @Test func aPlanItemWithOnlyItsRequiredAttributesHasTheDefaultValues() {
        let item = PlanItem(serviceName: "Orders")

        #expect(item == PlanItem(serviceName: "Orders", scenarioName: nil, responseMode: .proxy, delayMillis: 0))
    }

    @Test func aPlanAndATwistConfigurationWithOnlyTheirRequiredAttributesHaveTheDefaultValues() throws {
        let plan = try Plan(id: .named("plan-gold"), name: "Gold path")
        let twist = try TwistConfiguration(id: .named("twist-qa2"), name: "to-qa2")

        #expect(try plan == Plan(id: .named("plan-gold"), name: "Gold path", description: nil, tags: .empty, items: []))
        #expect(try twist == TwistConfiguration(id: .named("twist-qa2"), name: "to-qa2", pairs: []))
    }

    @Test func anOutboundProxyIsNotEnabledUnlessItIsSaidToBe() {
        #expect(OutboundProxy(url: "http://proxy.example.com:3128").isEnabled == false)
    }

    @Test func definitionsWithoutContentHaveNoDefinitionsAndNoSettings() {
        let definitions = Definitions()

        #expect(definitions == Definitions.empty)
        #expect(definitions.services.isEmpty)
        #expect(definitions.plans.isEmpty)
        #expect(definitions.twists.isEmpty)
        #expect(definitions.settings == Settings())
        #expect(Settings() == Settings(
            enabledTwistID: nil, outboundProxy: nil, universalErrorScenario: nil, defaultPlanID: nil
        ))
    }
}
