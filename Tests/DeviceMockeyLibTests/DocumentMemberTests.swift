import DeviceMockeyLib
import Testing

/// The scenarios of the requirements "Required members" and "Unknown members are refused".
struct DocumentMemberTests {
    static let documentsWithoutARequiredMember: [(String, String)] = [
        (#"{"services": [{"name": "Orders", "mockUrl": "orders"}]}"#, "services[0].id"),
        (#"{"services": [{"id": "svc-orders", "mockUrl": "orders"}]}"#, "services[0].name"),
        (#"{"services": [{"id": "svc-orders", "name": "Orders"}]}"#, "services[0].mockUrl"),
        (Document.withScenario(#"{"name": "gold"}"#), "services[0].scenarios[0].id"),
        (Document.withScenario(#"{"id": "scn-1"}"#), "services[0].scenarios[0].name"),
        (Document.withScenarioMembers(#""headers": [{"value": "a=1"}]"#), "services[0].scenarios[0].headers[0].name"),
        (
            Document.withScenarioMembers(#""headers": [{"name": "Accept"}]"#),
            "services[0].scenarios[0].headers[0].value"
        ),
        (#"{"plans": [{"name": "Gold path"}]}"#, "plans[0].id"),
        (#"{"plans": [{"id": "plan-gold"}]}"#, "plans[0].name"),
        (Document.withPlanMembers(#""items": [{"scenarioName": "ok"}]"#), "plans[0].items[0].serviceName"),
        (#"{"twists": [{"name": "to-qa2"}]}"#, "twists[0].id"),
        (#"{"twists": [{"id": "twist-qa2"}]}"#, "twists[0].name"),
        (Document.withPairs(#"{"destination": "qa2"}"#), "twists[0].pairs[0].origination"),
        (Document.withPairs(#"{"origination": "qa1"}"#), "twists[0].pairs[0].destination"),
        (Document.withSettings(#""outboundProxy": {"enabled": true}"#), "settings.outboundProxy.url"),
        (
            Document.withSettings(#""universalErrorScenario": {"scenarioId": "scn-error"}"#),
            "settings.universalErrorScenario.serviceId"
        ),
        (
            Document.withSettings(#""universalErrorScenario": {"serviceId": "svc-customers"}"#),
            "settings.universalErrorScenario.scenarioId"
        )
    ]

    static let documentsWithABlankIdentifier: [(String, String)] = [
        (Document.withScenario(#"{"id": " ", "name": "gold"}"#), "services[0].scenarios[0].id"),
        (#"{"services": [{"id": "", "name": "Orders", "mockUrl": "orders"}]}"#, "services[0].id"),
        (#"{"plans": [{"id": "\t", "name": "Gold path"}]}"#, "plans[0].id"),
        (#"{"twists": [{"id": "  ", "name": "to-qa2"}]}"#, "twists[0].id"),
        (Document.withService(#""defaultScenarioId": " ""#), "services[0].defaultScenarioId"),
        (Document.withService(#""errorScenarioId": " ""#), "services[0].errorScenarioId"),
        (Document.withSettings(#""enabledTwistId": " ""#), "settings.enabledTwistId"),
        (Document.withSettings(#""defaultPlanId": " ""#), "settings.defaultPlanId"),
        (
            Document.withSettings(#""universalErrorScenario": {"serviceId": " ", "scenarioId": "scn-error"}"#),
            "settings.universalErrorScenario.serviceId"
        )
    ]

    static let documentsWithAnUnknownMember: [(String, String)] = [
        (#"{"services": [], "history": []}"#, "history"),
        (Document.withScenarioMembers(#""weight": 1"#), "services[0].scenarios[0].weight"),
        (Document.withService(#""position": 3"#), "services[0].position"),
        (
            Document.withScenarioMembers(#""headers": [{"name": "Accept", "value": "*/*", "secure": true}]"#),
            "services[0].scenarios[0].headers[0].secure"
        ),
        (Document.withPlanMembers(#""applied": true"#), "plans[0].applied"),
        (Document.withPlanMembers(#""items": [{"serviceName": "Orders", "weight": 1}]"#), "plans[0].items[0].weight"),
        (
            Document.withPairs(#"{"origination": "qa1", "destination": "qa2", "regex": false}"#),
            "twists[0].pairs[0].regex"
        ),
        (Document.withSettings(#""tagFilter": "smoke""#), "settings.tagFilter"),
        (
            Document.withSettings(#""universalErrorScenario": {"serviceId": "a", "scenarioId": "b", "name": "c"}"#),
            "settings.universalErrorScenario.name"
        )
    ]

    @Test(arguments: documentsWithoutARequiredMember)
    func aDefinitionWithoutAMemberThatItMustStateIsRefused(document: String, path: String) throws {
        #expect(try refusal(of: document) == .missingMember(path: path))
    }

    @Test func theFaultOfAServiceWithoutAnIdentifierNamesTheMember() throws {
        let fault = try refusal(of: #"{"services": [{"name": "Orders", "mockUrl": "orders"}]}"#)

        #expect(fault.description.contains("id"))
    }

    @Test(arguments: documentsWithABlankIdentifier)
    func aDocumentWithABlankIdentifierIsRefused(document: String, path: String) throws {
        #expect(try refusal(of: document).invalidValuePath == path)
    }

    @Test(arguments: documentsWithAnUnknownMember)
    func aDocumentWithAMemberThatTheFormatDoesNotDefineIsRefused(document: String, path: String) throws {
        let fault = try refusal(of: document)

        #expect(fault == .unknownMember(path: path))
        #expect(fault.description.contains(path))
    }

    @Test func theCredentialsOfTheOutboundProxyAreNoMemberOfADocument() throws {
        let proxy = #"{"url": "http://proxy.example.com:3128", "credentials": {"username": "u", "password": "p"}}"#

        let fault = try refusal(of: Document.withSettings(#""outboundProxy": \#(proxy)"#))

        #expect(fault == .unknownMember(path: "settings.outboundProxy.credentials"))
    }

    @Test func ofSeveralUnknownMembersTheFirstInAlphabeticalOrderIsNamed() throws {
        #expect(try refusal(of: #"{"zeta": 1, "alpha": 2, "services": []}"#) == .unknownMember(path: "alpha"))
    }
}
