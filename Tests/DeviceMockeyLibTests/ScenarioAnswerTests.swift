@testable import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Static mode returns the default scenario", "Error scenario fallback when nothing matches",
/// and "Built-in response when no fallback exists" of the specification `scenario-responses`, and the delay of
/// a response in milliseconds. The cases are those of `StaticModeTest`, `DynamicModeTest`, and
/// `ResponseDelayTest` of Mockey Redux.
struct ScenarioAnswerTests {
    private let known: Scenario

    init() throws {
        known = try Mock.scenario("known", body: "known", criterion: .containing("known"))
    }

    /// Returns how a dynamic-mode service with the given scenarios answers a request with the query string.
    private func answer(
        _ scenarios: [Scenario],
        errorScenario: String? = nil,
        query: String = "q=other",
        method: String = "GET",
        universal: Scenario? = nil
    ) throws -> ScenarioAnswer {
        let service = try Mock.service(
            "Orders",
            realURLs: ["https://api.example.com/orders"],
            mode: .dynamic,
            scenarios: scenarios,
            errorScenario: errorScenario
        )
        let holder = try Mock.service("Holder", scenarios: universal.map { [$0] } ?? [])
        let reference = universal.map { ScenarioReference(serviceID: holder.id, scenarioID: $0.id) }
        let settings = Settings(universalErrorScenario: reference)
        let definitions = Definitions(services: [service, holder], settings: settings)
        return try ScenarioAnswer.inDynamicMode(
            of: service,
            variables: [],
            request: .of("https://api.example.com/orders?\(query)", method: method),
            definitions: definitions,
            ruleSets: RuleSets(definitions)
        )
    }

    @Test func theDefaultScenarioAnswersInStaticMode() throws {
        let gold = try Mock.scenario("gold", body: #"{"plan":"gold"}"#)
        let service = try Mock.service("Customers", scenarios: [Mock.scenario("silver"), gold], defaultScenario: "gold")

        let answer = try #require(ScenarioAnswer.inStaticMode(of: service))

        #expect(answer == .scenarioServed(gold))
        #expect(answer.scenario == gold)
        #expect(answer.response() == MockResponse(statusCode: 200, body: Data(#"{"plan":"gold"}"#.utf8)))
    }

    @Test func matchCriteriaAndMethodRestrictionsHaveNoSayInStaticMode() throws {
        let restricted = try Mock.scenario(
            "posted", body: "posted", criterion: .containing("never there"), method: "POST"
        )
        let matching = try Mock.scenario("matching", criterion: .containing("q"))
        let service = try Mock.service("Customers", scenarios: [matching, restricted], defaultScenario: "posted")

        #expect(ScenarioAnswer.inStaticMode(of: service) == .scenarioServed(restricted))
    }

    @Test func theScenarioThatMatchesBestAnswersInDynamicMode() throws {
        let longer = try Mock.scenario("longer", criterion: .containing("known order"))

        #expect(try answer([known, longer], query: "q=known+order") == .scenarioServed(longer))
        #expect(try answer([known, longer], query: "q=known") == .scenarioServed(known))
    }

    @Test func theErrorScenarioOfTheServiceAnswersWhenNoScenarioMatches() throws {
        let error = try Mock.scenario("error", body: "service error", status: 500)
        let universal = try Mock.scenario("universal", body: "universal error")

        let answer = try answer([known, error], errorScenario: "error", universal: universal)

        #expect(answer == .errorScenarioServed(error))
        #expect(answer.response() == MockResponse(statusCode: 500, body: Data("service error".utf8)))
    }

    @Test func theUniversalErrorScenarioAnswersForAServiceWithoutAnErrorScenario() throws {
        let retry = Header(name: "Retry-After", value: "30")
        let universal = try Mock.scenario("universal", body: "universal error", status: 503, headers: [retry])
        let response = MockResponse(statusCode: 503, headers: [retry], body: Data("universal error".utf8))

        let answer = try answer([known], universal: universal)

        #expect(answer == .errorScenarioServed(universal))
        #expect(answer.response() == response)
    }

    @Test func anErrorScenarioOfTheServiceThatDoesNotExistIsPassedOver() throws {
        let universal = try Mock.scenario("universal", status: 503)

        #expect(try answer([known], errorScenario: "gone", universal: universal) == .errorScenarioServed(universal))
        #expect(try answer([known], errorScenario: "gone").scenario == nil)
    }

    @Test func aUniversalErrorScenarioThatDoesNotExistLeavesTheBuiltInResponse() throws {
        let service = try Mock.service("Orders", mode: .dynamic, scenarios: [known])
        let gone = try ScenarioReference(serviceID: .named("svc-gone"), scenarioID: known.id)
        let definitions = Definitions(services: [service], settings: Settings(universalErrorScenario: gone))

        let answer = try ScenarioAnswer.inDynamicMode(
            of: service, variables: [], request: .of(), definitions: definitions, ruleSets: RuleSets(definitions)
        )

        #expect(answer.scenario == nil)
        #expect(answer.response().statusCode == 404)
    }

    @Test func withoutAnErrorScenarioTheRequestGetsTheStatus404AndAnExplanation() throws {
        let answer = try answer([known])

        let response = answer.response()
        let explanation = "No scenario of the service 'Orders' matches the request, and no error scenario is defined: "
            + "the service has none, and there is no universal error scenario."
        #expect(answer == .noScenarioMatched(explanation: explanation))
        #expect(answer.scenario == nil)
        #expect(response.statusCode == 404)
        #expect(response.headers == [Header(name: "Content-Type", value: "text/plain; charset=utf-8")])
        #expect(response.body == Data(explanation.utf8))
    }

    @Test func aScenarioWithoutACriterionLeavesTheAnswerToTheErrorScenario() throws {
        let unmatched = try Mock.scenario("no criterion", body: "never selected")
        let error = try Mock.scenario("error", status: 500)

        #expect(try answer([unmatched, error], errorScenario: "error") == .errorScenarioServed(error))
        #expect(try answer([unmatched]).scenario == nil)
    }

    @Test func aScenarioThatIsNotEligibleLeavesTheAnswerToTheErrorScenario() throws {
        let posted = try Mock.scenario("posted", criterion: .containing("order"), method: "POST")
        let error = try Mock.scenario("error", status: 405)

        let deleted = try answer([posted, error], errorScenario: "error", query: "q=order", method: "DELETE")
        let sent = try answer([posted, error], errorScenario: "error", query: "q=order", method: "POST")

        #expect(deleted == .errorScenarioServed(error))
        #expect(sent == .scenarioServed(posted))
    }

    @Test func anErrorScenarioThatMatchesTheRequestAnswersAsAMatch() throws {
        let error = try Mock.scenario("error", status: 500, criterion: .containing("fail"))

        #expect(try answer([known, error], errorScenario: "error", query: "q=fail") == .scenarioServed(error))
        #expect(try answer([known, error], errorScenario: "error", query: "q=other") == .errorScenarioServed(error))
    }

    @Test func theUniversalErrorScenarioCanBeAScenarioOfTheServiceItself() throws {
        let own = try Mock.scenario("own error", status: 502)
        let service = try Mock.service("Orders", mode: .dynamic, scenarios: [known, own])
        let reference = ScenarioReference(serviceID: service.id, scenarioID: own.id)
        let definitions = Definitions(services: [service], settings: Settings(universalErrorScenario: reference))

        let answer = try ScenarioAnswer.inDynamicMode(
            of: service, variables: [], request: .of(), definitions: definitions, ruleSets: RuleSets(definitions)
        )

        #expect(answer == .errorScenarioServed(own))
    }

    @Test func theDelayOfTheScenarioTakesThePlaceOfTheDelayOfTheService() throws {
        let slow = try Mock.scenario("slow", delay: 500)
        let quick = try Mock.scenario("quick", delay: 100)

        #expect(try ResponseDelay.milliseconds(of: Mock.service("Orders", delay: 100), scenario: slow) == 500)
        #expect(try ResponseDelay.milliseconds(of: Mock.service("Orders", delay: 5_000), scenario: quick) == 100)
    }

    @Test func theDelayOfTheServiceAppliesWhenTheScenarioHasNone() throws {
        let plain = try Mock.scenario("plain")

        #expect(try ResponseDelay.milliseconds(of: Mock.service("Orders", delay: 100), scenario: plain) == 100)
        #expect(try ResponseDelay.milliseconds(of: Mock.service("Orders"), scenario: plain) == 0)
    }

    @Test func anErrorScenarioWaitsForItsDelayAsAnyScenarioDoes() throws {
        let error = try Mock.scenario("error", status: 500, delay: 300)
        let service = try Mock.service("Orders", delay: 100)

        let answer = try answer([known, error], errorScenario: "error")

        #expect(answer == .errorScenarioServed(error))
        #expect(ResponseDelay.milliseconds(of: service, scenario: answer.scenario) == 300)
    }

    @Test func aResponseThatNoScenarioGivesWaitsForTheDelayOfTheService() throws {
        let service = try Mock.service("Orders", delay: 100)

        let answer = try answer([known])

        #expect(answer.scenario == nil)
        #expect(ResponseDelay.milliseconds(of: service, scenario: answer.scenario) == 100)
    }

    @Test func aDelayThatIsNotGreaterThanZeroIsNone() throws {
        let negative = try Mock.scenario("negative", delay: -5)

        #expect(try ResponseDelay.milliseconds(of: Mock.service("Orders", delay: -100), scenario: nil) == 0)
        #expect(try ResponseDelay.milliseconds(of: Mock.service("Orders", delay: -100), scenario: negative) == 0)
        #expect(try ResponseDelay.milliseconds(of: Mock.service("Orders", delay: 100), scenario: negative) == 100)
    }
}
