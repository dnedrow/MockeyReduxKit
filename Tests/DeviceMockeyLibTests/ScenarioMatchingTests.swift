@testable import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Method restriction in dynamic mode", "Text criterion matching and score", "Rule criterion
/// matching and score", and "Best match selection" of the specification `scenario-responses`, with the cases of
/// `ScenarioMatchingTest` of Mockey Redux.
struct ScenarioMatchingTests {
    private let quotes = "https://api.example.com/quotes"

    /// Returns a scenario with a text criterion, whose response body is its name.
    private func text(
        _ name: String,
        _ criterion: String,
        method: String? = nil,
        id: String? = nil
    ) throws -> Scenario {
        try Mock.scenario(name, id: id, body: name, criterion: .containing(criterion), method: method)
    }

    /// Returns a scenario whose criterion is a rule set with the given groups of rules.
    private func rules(_ name: String, _ groups: KeyValuePairs<String, [Rules.Members]>) throws -> Scenario {
        try Mock.scenario(name, body: name, criterion: .rules(source: Rules.source(groups)))
    }

    /// Returns the matches of the scenarios of a dynamic-mode service for a request that reaches the service
    /// through its real URL.
    private func matches(
        _ scenarios: [Scenario],
        for request: MockRequest,
        realURL: String = "https://api.example.com/quotes"
    ) throws -> [ScenarioMatch] {
        let service = try Mock.service("Quotes", realURLs: [realURL], mode: .dynamic, scenarios: scenarios)
        let definitions = Definitions(services: [service])
        let content = RequestContent(request)
        let candidate = try #require(RoutingTable(definitions).route(Target(content.url)))
        return ScenarioMatching.matches(
            of: service, variables: candidate.variables, request: content, ruleSets: RuleSets(definitions)
        )
    }

    /// Returns the name of the scenario that answers the request in dynamic mode, or `nil` when none matches.
    private func selected(_ scenarios: [Scenario], for request: MockRequest) throws -> String? {
        try ScenarioMatching.best(of: matches(scenarios, for: request))?.scenario.name
    }

    @Test func aScenarioRestrictedToAnotherMethodIsSkipped() throws {
        let posted = try text("posted", "order", method: "POST")

        #expect(try matches([posted], for: .to("\(quotes)?q=order")).isEmpty)
        #expect(try matches([posted], for: .to("\(quotes)?q=order", method: "POST")).map(\.scenario) == [posted])
    }

    @Test func theRestrictionStarAdmitsEveryMethod() throws {
        let any = try text("any", "order", method: "*")

        #expect(try matches([any], for: .to("\(quotes)?q=order", method: "DELETE")).map(\.scenario) == [any])
        #expect(any.admits("GET"))
    }

    @Test func aRestrictionIsComparedWithoutRegardToLetterCase() throws {
        let posted = try text("posted", "order", method: "post")

        #expect(try matches([posted], for: .to("\(quotes)?q=order", method: "POST")).map(\.scenario) == [posted])
        #expect(try text("put", "order", method: "PUT").admits("put"))
    }

    @Test func aScenarioWithoutARestrictionAdmitsEveryMethod() throws {
        #expect(try text("open", "order").admits("PATCH"))
        #expect(try text("blank", "order", method: "  ").admits("PATCH"))
        #expect(try text("padded", "order", method: " POST ").admits("POST"))
        #expect(try text("padded", "order", method: " POST ").admits("GET") == false)
    }

    @Test func aSkippedScenarioLeavesTheAnswerToAnother() throws {
        let scenarios = try [text("posted", "order 66", method: "POST"), text("any", "order")]

        #expect(try selected(scenarios, for: .to("\(quotes)?q=order+66")) == "any")
        #expect(try selected(scenarios, for: .to("\(quotes)?q=order+66", method: "POST")) == "posted")
    }

    @Test func aTextCriterionIsFoundWithoutRegardToLetterCase() throws {
        let goog = try text("goog", "GOOG")

        #expect(try matches([goog], for: .to("\(quotes)?ticker=goog")) == [ScenarioMatch(scenario: goog, score: 4)])
        #expect(try matches([goog], for: .to("\(quotes)?ticker=GooG")) == [ScenarioMatch(scenario: goog, score: 4)])
        #expect(try matches([goog], for: .to("\(quotes)?ticker=msft")).isEmpty)
    }

    @Test func aTextCriterionIsLookedForWithTheWhitespaceAroundItAndScoredWithoutIt() throws {
        let padded = try text("padded", " gold ")

        #expect(try matches([padded], for: .to("\(quotes)?q=a+gold+b")) == [ScenarioMatch(scenario: padded, score: 4)])
        #expect(try matches([padded], for: .to("\(quotes)?q=gold")).isEmpty)
        #expect(try matches([text("tabbed", " goog\t")], for: .to("\(quotes)?ticker=+goog%09")).map(\.score) == [4])
    }

    @Test func theScoreOfATextCriterionIsCountedInCodeUnits() throws {
        #expect(try matches([text("smile", "😀")], for: .to("\(quotes)?q=%F0%9F%98%80")).map(\.score) == [2])
    }

    @Test func aRuleSetCriterionIsMetWhenTheRequestSatisfiesIt() throws {
        let byURL = try rules("customer 123", ["url": [Rules.required(#"\b123\b"#)]])
        let realURL = "https://api.example.com/customer/{id}"

        #expect(try matches([byURL], for: .to("https://api.example.com/customer/123"), realURL: realURL)
            == [ScenarioMatch(scenario: byURL, score: 1)])
        #expect(try matches([byURL], for: .to("https://api.example.com/customer/1234"), realURL: realURL).isEmpty)
    }

    @Test func theScoreOfARuleSetIsTheNumberOfRulesThatTheRequestSatisfies() throws {
        let partial = try rules("partial", [
            "headers": [Rules.string("gold", key: "X-Tier"), Rules.string("", key: "page_id")],
            "url": [Rules.string("quotes")]
        ])
        let gold = Header(name: "X-Tier", value: "gold")
        let twoRules = ScenarioMatch(scenario: partial, score: 2)

        #expect(try matches([partial], for: .to(quotes, headers: [gold])) == [twoRules])
        #expect(try matches([partial], for: .to(quotes)).map(\.score) == [1])
    }

    @Test func aRuleSetThatIsNotWellFormedNeverMatches() throws {
        let broken = try Mock.scenario("broken", criterion: .rules(source: "not a rule set"))
        let invalid = try rules("invalid", ["url": [Rules.required("([a-z")]])

        #expect(try matches([broken, invalid], for: .to(quotes)).isEmpty)
    }

    @Test func theLongerTextCriterionWins() throws {
        let scenarios = try [text("A", "123"), text("B", "ABC123")]

        #expect(try selected(scenarios, for: .to("\(quotes)?code=ABC123")) == "B")
        #expect(try selected(scenarios, for: .to("\(quotes)?code=123")) == "A")
    }

    @Test func equalScoresGoToTheNameThatSortsFirstWithoutRegardToLetterCase() throws {
        let scenarios = try [text("beta", "abc"), text("Alpha", "xyz")]

        #expect(try selected(scenarios, for: .to("\(quotes)?q=abcxyz")) == "Alpha")
        #expect(try selected(scenarios.reversed(), for: .to("\(quotes)?q=abcxyz")) == "Alpha")
    }

    @Test func equalScoresAndNamesGoToTheScenarioThatComesFirst() throws {
        let first = try text("gold", "abc", id: "scn-first")
        let second = try text("GOLD", "xyz", id: "scn-second")
        let request = try MockRequest.to("\(quotes)?q=abcxyz")

        #expect(try ScenarioMatching.best(of: matches([first, second], for: request))?.scenario == first)
        #expect(try ScenarioMatching.best(of: matches([second, first], for: request))?.scenario == second)
    }

    @Test func theHigherScoreWinsWhateverTheNamesAndTheOrder() throws {
        let scenarios = try [text("a short", "ab"), text("z long", "abcd")]

        #expect(try selected(scenarios, for: .to("\(quotes)?q=abcd")) == "z long")
        #expect(try selected(scenarios.reversed(), for: .to("\(quotes)?q=abcd")) == "z long")
    }

    @Test func aTextCriterionAndARuleSetCompeteByTheirScores() throws {
        let five = try rules("five rules", [
            "parameters": [Rules.string("gold", key: "tier"), Rules.string("1", key: "a"), Rules.string("2", key: "b")],
            "url": [Rules.string("quotes"), Rules.required("^https")]
        ])
        let one = try rules("one rule", ["url": [Rules.string("quotes")]])
        let gold = try text("gold", "gold")

        #expect(try selected([gold, five], for: .to("\(quotes)?tier=gold&a=1&b=2")) == "five rules")
        #expect(try selected([gold, one], for: .to("\(quotes)?tier=gold&a=1&b=2")) == "gold")
    }

    @Test func aScenarioWithoutACriterionIsNeverSelected() throws {
        let plain = try Mock.scenario("plain")

        #expect(try matches([plain], for: .to("\(quotes)?q=plain")).isEmpty)
        #expect(try selected([plain], for: .to("\(quotes)?q=plain")) == nil)
        #expect(ScenarioMatching.best(of: []) == nil)
    }
}
