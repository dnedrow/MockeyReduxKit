import DeviceMockeyLib
import Testing

/// The scenarios of the requirement "Omitted members have their default values".
struct DocumentDefaultsTests {
    @Test func theExportOfAServerWithoutDefinitionsHoldsNoDefinitions() throws {
        let read = try definitions(of: #"{"formatVersion": 1}"#)

        #expect(read == Definitions.empty)
        #expect(read.services.isEmpty)
        #expect(read.plans.isEmpty)
        #expect(read.twists.isEmpty)
        #expect(read.settings == Settings())
    }

    @Test func anObjectWithoutMembersHoldsNoDefinitions() throws {
        #expect(try definitions(of: "{}") == Definitions.empty)
    }

    @Test func aServiceWithOnlyItsRequiredMembersHasTheDefaultValues() throws {
        let document = #"{"services": [{"id": "svc-orders", "name": "Orders", "mockUrl": "orders"}]}"#

        let read = try definitions(of: document)

        #expect(try read.services == [Service(id: .named("svc-orders"), name: "Orders", mockURL: "orders")])
    }

    @Test func aScenarioWithOnlyItsRequiredMembersHasTheDefaultValues() throws {
        let read = try definitions(of: Document.withScenario(#"{"id": "scn-error", "name": "error"}"#))

        #expect(try read.onlyScenario == Scenario(id: .named("scn-error"), name: "error"))
    }

    @Test func aPlanATwistConfigurationAndAnOutboundProxyWithOnlyTheirRequiredMembersHaveTheDefaultValues() throws {
        let document = """
            {
              "plans": [{"id": "plan-gold", "name": "Gold path", "items": [{"serviceName": "Orders"}]}],
              "twists": [{"id": "twist-qa2", "name": "to-qa2"}],
              "settings": {"outboundProxy": {"url": "http://proxy.example.com:3128"}}
            }
            """

        let read = try definitions(of: document)

        let plan = try Plan(id: .named("plan-gold"), name: "Gold path", items: [PlanItem(serviceName: "Orders")])
        #expect(read.plans == [plan])
        #expect(try read.twists == [TwistConfiguration(id: .named("twist-qa2"), name: "to-qa2")])
        #expect(read.settings == Settings(outboundProxy: OutboundProxy(url: "http://proxy.example.com:3128")))
        #expect(read.settings.outboundProxy?.isEnabled == false)
    }

    @Test func settingsWithoutMembersAreNoSettings() throws {
        #expect(try definitions(of: #"{"settings": {}}"#).settings == Settings())
    }
}
