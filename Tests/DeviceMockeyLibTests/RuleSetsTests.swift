@testable import DeviceMockeyLib
import Testing

/// The rule sets of definitions: the scenario of "Rule sets that are not well formed" of the specification
/// `rule-sets`, and the rule sets and expressions of the rule set documentation of Mockey Redux.
struct RuleSetsTests {
    /// The rule set under "Format" in `docs/rules.md` of Mockey Redux.
    private let documented = #"""
        {
          "parameters": [
            {
              "key": "ticker",
              "desc": "The ticker must contain the letter g: GOOG passes, FB does not.",
              "value_rule_arg": "g",
              "value_rule_type": "string_required"
            },
            {
              "key": "date",
              "desc": "A date is optional. When there is one, it must look like 11/23/2026.",
              "value_rule_arg": "^\\d{2}/\\d{2}/\\d{4}$",
              "value_rule_type": "regex_optional"
            }
          ],
          "headers": [
            {
              "key": "page_id",
              "desc": "page_id is mandatory",
              "value_rule_arg": "",
              "value_rule_type": "string_required"
            }
          ],
          "body": [
            {
              "desc": "The body must have an amount.",
              "value_rule_arg": "\"amount\":\\s*\\d+",
              "value_rule_type": "regex_required"
            }
          ],
          "url": [
            {
              "desc": "The URL must name the customer 123.",
              "value_rule_arg": "\\b123\\b",
              "value_rule_type": "regex_required"
            }
          ]
        }
        """#

    @Test func theCriterionOfAScenarioIsReadOnceForItsDefinitions() throws {
        let source = try Rules.source(["url": [Rules.required(#"\b123\b"#)]])
        let ruled = try Mock.scenario("by rules", criterion: .rules(source: source))
        let text = try Mock.scenario("by text", criterion: .containing("123"))
        let plain = try Mock.scenario("plain")
        let ruleSets = try RuleSets(Definitions(services: [Mock.service("Customers", scenarios: [ruled, text, plain])]))

        #expect(try ruleSets.criterion(of: ruled) == .wellFormed(Rules.wellFormed(source)))
        #expect(ruleSets.criterion(of: text) == nil)
        #expect(ruleSets.criterion(of: plain) == nil)
    }

    @Test func aCriterionThatTheDefinitionsDoNotHoldIsReadWhenItIsAskedFor() throws {
        let source = try Rules.source(["url": [Rules.string("123")]])
        let other = try Mock.scenario("elsewhere", criterion: .rules(source: source))

        #expect(try RuleSets(.empty).criterion(of: other) == .wellFormed(Rules.wellFormed(source)))
    }

    @Test func anImportedScenarioWithARuleSetThatCannotBeReadNeverMatchesAndKeepsItsText() throws {
        let definitions = try definitions(of: Document.withCriterion(#"{"type": "rules", "source": "not a rule set"}"#))
        let scenario = try definitions.onlyScenario

        let reading = try #require(RuleSets(definitions).criterion(of: scenario))

        #expect(scenario.matchCriterion == .rules(source: "not a rule set"))
        #expect(reading.ruleSet == nil)
        #expect(try reading.evaluate(.of()) == .neverSatisfied)
    }

    @Test func aRuleSetWithAnExpressionThatCannotBeReadIsNeverSatisfied() throws {
        let source = try Rules.source(["url": [Rules.required("([a-z"), Rules.string("customer")]])

        #expect(try RuleSetReading(source).evaluate(.of()) == .neverSatisfied)
    }

    @Test func theDocumentedRuleSetIsEvaluatedAsItsDocumentationSays() throws {
        let rules = try Rules.wellFormed(documented)

        let evaluation = try rules.evaluate(.of("https://api.example.com/customer/123?ticker=msft"))

        #expect(rules.rules.count == 5)
        #expect(evaluation.isSatisfied)
        #expect(evaluation.satisfiedRuleCount == 2)
        #expect(evaluation.failedRules.map(\.group) == [.parameters, .headers, .body])
        #expect(evaluation.failedRules.map(\.key) == ["ticker", "page_id", nil])
    }

    @Test(arguments: [
        (#"^\d{2}/\d{2}/\d{4}$"#, "11/23/2026", true),
        (#"^\d{2}/\d{2}/\d{4}$"#, "tomorrow", false),
        (#""amount":\s*\d+"#, #"{"amount": 25}"#, true),
        (#"\b123\b"#, "https://api.example.com/customer/123", true),
        (#"\b123\b"#, "https://api.example.com/customer/1234", false),
        (#"\d+"#, "order 66", true),
        (#"^\d+$"#, "order 66", false),
        (#"^\d+$"#, "66", true),
        ("goog", "GOOG", false),
        ("(?i)goog", "GOOG", true)
    ])
    func theDocumentedExpressionsCompileAndFindWhatTheDocumentationSays(
        expression: String,
        value: String,
        isFound: Bool
    ) throws {
        let rule = try Rule(group: .body, key: nil, type: .regexRequired, argument: expression)

        #expect(rule.isSatisfied(by: [value]) == isFound)
    }

    /// The expressions of a rule set are those of ICU, and `README.md` names where they differ from those of
    /// Java, which Mockey Redux reads: these three find nothing outside ASCII there.
    @Test(arguments: [
        (#"^\d$"#, "\u{0663}"),
        (#"^\w$"#, "\u{00E9}"),
        (#"^\s$"#, "\u{00A0}")
    ])
    func anExpressionAlsoFindsCharactersOutsideASCII(expression: String, value: String) throws {
        let rule = try Rule(group: .body, key: nil, type: .regexRequired, argument: expression)

        #expect(rule.isSatisfied(by: [value]))
    }

    @Test func theFlagOfJavaForUnicodeCharacterClassesIsNotKnown() {
        let flagged = Rules.single("body", #""value_rule_arg": "(?U)\\d", "value_rule_type": "regex_required""#)

        #expect(Rules.problems(of: flagged).count == 1)
        #expect(Rules.problems(of: flagged).first?.contains("'(?U)\\d'") == true)
    }
}
