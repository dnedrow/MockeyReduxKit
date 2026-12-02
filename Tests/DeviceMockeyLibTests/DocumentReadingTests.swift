import DeviceMockeyLib
import Foundation
import Testing

/// The documents of Mockey Redux, and the scenarios of the requirements "Order is kept", "Rule sets and
/// schemas are kept as text", "Tag normalization", and "References are kept as the document states them".
struct DocumentReadingTests {
    @Test func theDocumentWithEveryKindOfDefinitionIsReadAsMockeyReduxMeansIt() throws {
        let read = try DefinitionsDocument.definitions(from: Fixture.full.data)

        #expect(try read == Sample.full())
    }

    @Test func theSmallDocumentIsReadAsMockeyReduxMeansIt() throws {
        let read = try DefinitionsDocument.definitions(from: Fixture.small.data)

        #expect(try read == Sample.small())
    }

    @Test func theExportOfAServerWithoutDefinitionsIsRead() throws {
        #expect(try DefinitionsDocument.definitions(from: Fixture.empty.data) == Definitions.empty)
    }

    @Test func aDocumentWithAByteOrderMarkIsReadAsTheDocumentWithoutIt() throws {
        let marked = try Data([0xEF, 0xBB, 0xBF]) + Fixture.small.data

        #expect(try DefinitionsDocument.definitions(from: marked) == Sample.small())
    }

    @Test func theScenariosOfAServiceAreInTheOrderOfTheDocument() throws {
        let read = try DefinitionsDocument.definitions(from: Fixture.full.data)

        #expect(read.services.first?.scenarios.map(\.name) == ["gold customer", "by rules", "error"])
    }

    @Test func aHeaderThatOccursTwiceIsKeptTwiceAndInItsPlace() throws {
        let headers = """
            "headers": [
              {"name": "Set-Cookie", "value": "a=1"},
              {"name": "Content-Type", "value": "application/json"},
              {"name": "Set-Cookie", "value": "b=2"}
            ]
            """

        let read = try definitions(of: Document.withScenarioMembers(headers))

        #expect(try read.onlyScenario.headers == [
            Header(name: "Set-Cookie", value: "a=1"),
            Header(name: "Content-Type", value: "application/json"),
            Header(name: "Set-Cookie", value: "b=2")
        ])
    }

    @Test func everyListIsInTheOrderOfTheDocument() throws {
        let document = """
            {
              "services": [
                {"id": "svc-z", "name": "Zeta", "mockUrl": "zeta", "realUrls": ["http://b.test/z", "http://a.test/z"]},
                {"id": "svc-a", "name": "Alpha", "mockUrl": "alpha"}
              ],
              "plans": [
                {"id": "plan-2", "name": "Second", "items": [{"serviceName": "Zeta"}, {"serviceName": "Alpha"}]},
                {"id": "plan-1", "name": "First"}
              ],
              "twists": [
                {"id": "twist-2", "name": "second", "pairs": [
                  {"origination": "qa2", "destination": "qa3"},
                  {"origination": "qa1", "destination": "qa2"}
                ]},
                {"id": "twist-1", "name": "first"}
              ]
            }
            """

        let read = try definitions(of: document)

        #expect(read.services.map(\.name) == ["Zeta", "Alpha"])
        #expect(read.services.first?.realURLs == ["http://b.test/z", "http://a.test/z"])
        #expect(read.plans.map(\.name) == ["Second", "First"])
        #expect(read.plans.first?.items.map(\.serviceName) == ["Zeta", "Alpha"])
        #expect(read.twists.map(\.name) == ["second", "first"])
        #expect(read.twists.first?.pairs.map(\.origination) == ["qa2", "qa1"])
    }

    @Test func aRuleSetThatIsNotWellFormedIsKeptAsItsText() throws {
        let read = try definitions(of: Document.withCriterion(#"{"type": "rules", "source": "not a rule set"}"#))

        #expect(try read.onlyScenario.matchCriterion == .rules(source: "not a rule set"))
    }

    @Test func requestRulesAndAResponseSchemaAreKeptCharacterForCharacter() throws {
        let members = #""requestRules": "{ \"headers\": [ ] }", "responseSchema": "{ \"type\" : no schema""#

        let service = try #require(try definitions(of: Document.withService(members)).services.first)

        #expect(service.requestRules == #"{ "headers": [ ] }"#)
        #expect(service.responseSchema == #"{ "type" : no schema"#)
    }

    @Test func theTagsOfServicesScenariosAndPlansAreNormalized() throws {
        let document = """
            {
              "services": [{
                "id": "svc-1", "name": "Customers", "mockUrl": "customer/{id}",
                "tags": ["Regression  smoke", "REGRESSION"],
                "scenarios": [{"id": "scn-1", "name": "gold", "tags": ["Smoke REGRESSION"]}]
              }],
              "plans": [{"id": "plan-1", "name": "Gold path", "tags": ["smoke", "Regression", "smoke"]}]
            }
            """

        let read = try definitions(of: document)

        #expect(read.services.first?.tags.words == ["regression", "smoke"])
        #expect(try read.onlyScenario.tags.words == ["regression", "smoke"])
        #expect(read.plans.first?.tags.words == ["regression", "smoke"])
    }

    @Test func aDefaultScenarioThatTheServiceDoesNotHaveIsKept() throws {
        let members = #""defaultScenarioId": "scn-gone", "errorScenarioId": "scn-elsewhere""#

        let service = try #require(try definitions(of: Document.withService(members)).services.first)

        #expect(try service.defaultScenarioID == .named("scn-gone"))
        #expect(try service.errorScenarioID == .named("scn-elsewhere"))
        #expect(service.scenarios.isEmpty)
    }

    @Test func aPlanItemForAServiceThatTheDocumentDoesNotHaveIsKept() throws {
        let items = #""items": [{"serviceName": "Billing", "scenarioName": "paid"}]"#

        let read = try definitions(of: Document.withPlanMembers(items))

        #expect(read.plans.first?.items == [PlanItem(serviceName: "Billing", scenarioName: "paid")])
        #expect(read.services.isEmpty)
    }

    @Test func settingsThatNameNothingAreKept() throws {
        let members = """
            "enabledTwistId": "twist-gone", "defaultPlanId": "plan-gone",
            "universalErrorScenario": {"serviceId": "svc-gone", "scenarioId": "scn-gone"}
            """

        let read = try definitions(of: Document.withSettings(members))

        #expect(try read.settings == Settings(
            enabledTwistID: .named("twist-gone"),
            universalErrorScenario: ScenarioReference(serviceID: .named("svc-gone"), scenarioID: .named("scn-gone")),
            defaultPlanID: .named("plan-gone")
        ))
    }

    @Test func noRuleAcrossDefinitionsIsChecked() throws {
        let service = #"{"id": "svc-1", "name": "Orders", "mockUrl": "orders"}"#

        let read = try definitions(of: #"{"services": [\#(service), \#(service)]}"#)

        #expect(read.services.count == 2)
    }
}
