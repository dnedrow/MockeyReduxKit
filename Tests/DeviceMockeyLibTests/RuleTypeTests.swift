@testable import DeviceMockeyLib
import Testing

/// The scenarios of "Rule type string_required", "Rule type regex_required", "Rule type regex_optional", and
/// "Group and rule set satisfaction" of the specification `rule-sets`, with the cases of `RuleEvaluationTest`
/// of Mockey Redux.
struct RuleTypeTests {
    private let quote = "https://api.example.com/quote"

    private func isSatisfied(
        _ groups: KeyValuePairs<String, [Rules.Members]>,
        by request: RequestContent
    ) throws -> Bool {
        try Rules.ruleSet(groups).evaluate(request).isSatisfied
    }

    @Test func aStringRuleIsSatisfiedByAValueThatContainsItsArgument() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.string("g", key: "ticker")]]

        #expect(try isSatisfied(rules, by: .of("\(quote)?ticker=GOOG")))
        #expect(try isSatisfied(rules, by: .of("\(quote)?ticker=FB")) == false)
    }

    @Test func aStringRuleIgnoresTheLetterCaseAndTheWhitespaceAroundItsArgument() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.string(" \tGOOG\n ", key: "ticker")]]

        #expect(try isSatisfied(rules, by: .of("\(quote)?ticker=xgoogx")))
        #expect(try isSatisfied(rules, by: .of("\(quote)?ticker=go+og")) == false)
    }

    @Test func aStringRuleKeepsTheWhitespaceInsideItsArgument() throws {
        let rules: KeyValuePairs = ["body": [Rules.string("jane doe")]]

        #expect(try isSatisfied(rules, by: .of(method: "POST", body: "name: Jane Doe")))
        #expect(try isSatisfied(rules, by: .of(method: "POST", body: "name: JaneDoe")) == false)
    }

    @Test func oneValueOfSeveralIsEnough() throws {
        let accept = [Header(name: "Accept", value: "text/plain"), Header(name: "Accept", value: "application/json")]
        let request = try RequestContent.of("\(quote)?ticker=MSFT&ticker=GOOG&id=1&id=22", headers: accept)

        #expect(try isSatisfied(["parameters": [Rules.string("goog", key: "ticker")]], by: request))
        #expect(try isSatisfied(["parameters": [Rules.required("^22$", key: "id")]], by: request))
        #expect(try isSatisfied(["headers": [Rules.string("json", key: "accept")]], by: request))
        #expect(try isSatisfied(["parameters": [Rules.required("^122$", key: "id")]], by: request) == false)
    }

    @Test func anEmptyArgumentAsksOnlyForAValue() throws {
        let rules: KeyValuePairs = ["headers": [Rules.string("", key: "page_id")]]

        #expect(try isSatisfied(rules, by: .of(headers: [Header(name: "page_id", value: "home")])))
        #expect(try isSatisfied(rules, by: .of(headers: [Header(name: "page_id", value: "")])))
        #expect(try isSatisfied(rules, by: .of(headers: [Header(name: "page", value: "home")])) == false)
    }

    @Test func aRequiredRuleFailsWhenItsKeyIsAbsent() throws {
        #expect(try isSatisfied(["headers": [Rules.string("home", key: "page_id")]], by: .of()) == false)
        #expect(try isSatisfied(["headers": [Rules.string("", key: "page_id")]], by: .of()) == false)
        #expect(try isSatisfied(["parameters": [Rules.required(".*", key: "ticker")]], by: .of()) == false)
    }

    @Test func aRegexRuleIsSatisfiedWhenItsExpressionIsFound() throws {
        let rules: KeyValuePairs = ["body": [Rules.required(#""amount":\s*\d+"#)]]

        #expect(try isSatisfied(rules, by: .of(method: "POST", body: #"{"amount": 25}"#)))
        #expect(try isSatisfied(rules, by: .of(method: "POST", body: #"{"amount": "none"}"#)) == false)
    }

    @Test func anExpressionIsSearchedForInAValue() throws {
        let anywhere: KeyValuePairs = ["body": [Rules.required(#"\d+"#)]]
        let whole: KeyValuePairs = ["parameters": [Rules.required(#"^\d{3}$"#, key: "id")]]

        #expect(try isSatisfied(anywhere, by: .of(method: "POST", body: "order 66")))
        #expect(try isSatisfied(whole, by: .of("\(quote)?id=123")))
        #expect(try isSatisfied(whole, by: .of("\(quote)?id=12a")) == false)
        #expect(try isSatisfied(whole, by: .of("\(quote)?id=1234")) == false)
    }

    @Test func anExpressionRegardsLetterCase() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.required("goog", key: "ticker")]]

        #expect(try isSatisfied(rules, by: .of("\(quote)?ticker=goog")))
        #expect(try isSatisfied(rules, by: .of("\(quote)?ticker=GOOG")) == false)
    }

    @Test func aRequiredRegexRuleFailsWithoutABody() throws {
        #expect(try isSatisfied(["body": [Rules.required(".*")]], by: .of()) == false)
    }

    @Test func anOptionalRuleIsSatisfiedWhenThereIsNothingToEvaluate() throws {
        let parameter = try Rules.ruleSet(["parameters": [Rules.optional(#"^\d{2}/\d{2}/\d{4}$"#, key: "date")]])
        let satisfied = RuleSetEvaluation(isSatisfied: true, satisfiedRuleCount: 1, failedRules: [])

        #expect(try parameter.evaluate(.of()) == satisfied)
        #expect(try parameter.evaluate(.of("\(quote)?ticker=goog")).isSatisfied)
        #expect(try isSatisfied(["body": [Rules.optional(#"\d+"#)]], by: .of()))
    }

    @Test func anOptionalRuleFailsForAValueThatDoesNotMatch() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.optional(#"^\d{2}/\d{2}/\d{4}$"#, key: "date")]]
        let digits: KeyValuePairs = ["body": [Rules.optional(#"\d+"#)]]

        #expect(try isSatisfied(rules, by: .of("\(quote)?date=tomorrow")) == false)
        #expect(try isSatisfied(rules, by: .of("\(quote)?date=11%2F23%2F2026")))
        #expect(try isSatisfied(digits, by: .of(method: "POST", body: "no digits")) == false)
    }

    @Test func anOptionalRuleWithTheKeyStarIsSatisfiedWithoutParameters() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.optional(#"^\d+$"#, key: "*")]]

        #expect(try isSatisfied(rules, by: .of()))
        #expect(try isSatisfied(rules, by: .of("\(quote)?n=12")))
        #expect(try isSatisfied(rules, by: .of("\(quote)?n=x")) == false)
    }

    @Test func oneSatisfiedGroupIsEnough() throws {
        let rules = try Rules.ruleSet([
            "headers": [Rules.string("", key: "page_id")], "url": [Rules.required(#"\b123\b"#)]
        ])
        let unsatisfied = try Rule(group: .headers, key: "page_id", type: .stringRequired, argument: "")

        let evaluation = try rules.evaluate(.of())

        #expect(evaluation.isSatisfied)
        #expect(evaluation.satisfiedRuleCount == 1)
        #expect(evaluation.failedRules == [unsatisfied])
    }

    @Test func allRulesOfAGroupMustHold() throws {
        let rules = try Rules.ruleSet([
            "parameters": [Rules.string("goog", key: "ticker"), Rules.string("nasdaq", key: "exchange")]
        ])

        let evaluation = try rules.evaluate(.of("\(quote)?ticker=goog&exchange=nyse"))

        #expect(evaluation.isSatisfied == false)
        #expect(evaluation.satisfiedRuleCount == 1)
        #expect(evaluation.failedRules.map(\.key) == ["exchange"])
        #expect(try rules.evaluate(.of("\(quote)?ticker=goog&exchange=nasdaq")).isSatisfied)
    }

    @Test func aRuleSetIsNotSatisfiedWhenNoneOfItsGroupsIs() throws {
        let rules = try Rules.ruleSet([
            "parameters": [Rules.string("goog", key: "ticker")], "body": [Rules.string("username")]
        ])

        let evaluation = try rules.evaluate(.of("\(quote)?ticker=fb"))

        #expect(evaluation == RuleSetEvaluation(isSatisfied: false, satisfiedRuleCount: 0, failedRules: rules.rules))
    }

    @Test func aRuleSetWithoutRulesIsNeverSatisfied() throws {
        let request = try RequestContent.of("\(quote)?ticker=goog", method: "POST", body: "username")
        let everyGroup = #"{"parameters": [], "headers": [], "body": [], "url": []}"#

        #expect(try Rules.wellFormed("{}").evaluate(request) == .neverSatisfied)
        #expect(try Rules.wellFormed(#"{"url": []}"#).evaluate(request).isSatisfied == false)
        #expect(try Rules.wellFormed(everyGroup).evaluate(request).isSatisfied == false)
    }

    @Test func aGroupWithoutRulesDoesNotSatisfyARuleSet() throws {
        let rule = #"{"value_rule_arg": "username", "value_rule_type": "string_required"}"#
        let rules = try Rules.wellFormed(#"{"parameters": [], "body": [\#(rule)]}"#)

        #expect(try rules.evaluate(.of("\(quote)?ticker=goog")).isSatisfied == false)
        #expect(try rules.evaluate(.of(method: "POST", body: "username")).isSatisfied)
    }

    @Test func theCountCoversTheSatisfiedRulesOfAllGroups() throws {
        let rules = try Rules.ruleSet([
            "parameters": [Rules.string("goog", key: "ticker"), Rules.string("nasdaq", key: "exchange")],
            "headers": [Rules.optional("^gold$", key: "X-Tier")],
            "body": [Rules.string("username")]
        ])

        let evaluation = try rules.evaluate(.of("\(quote)?ticker=goog", method: "POST", body: "username=jane"))

        #expect(evaluation.isSatisfied)
        #expect(evaluation.satisfiedRuleCount == 3)
        #expect(evaluation.failedRules.map(\.key) == ["exchange"])
    }

    @Test func aRuleSetWithOneURLRuleThatIsSatisfiedCountsOne() throws {
        let rules = try Rules.ruleSet(["url": [Rules.required(#"\b123\b"#)]])
        let satisfied = RuleSetEvaluation(isSatisfied: true, satisfiedRuleCount: 1, failedRules: [])

        #expect(try rules.evaluate(.of()) == satisfied)
    }
}
