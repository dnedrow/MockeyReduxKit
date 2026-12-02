@testable import DeviceMockeyLib
import Testing

/// The scenarios of "Rule set format", "Texts of a rule", and "Regular expressions must compile" of the
/// specification `rule-sets`, and the cases of `RuleSetTest` of Mockey Redux.
struct RuleSetReadingTests {
    /// The members of a `string_required` rule with the argument `a`, after the given other members.
    private func string(_ argument: String = #""a""#, others: String = "") -> String {
        #"\#(others)"value_rule_arg": \#(argument), "value_rule_type": "string_required""#
    }

    /// Returns what is wrong with a rule set whose only rule has the given JSON value as its type.
    private func problems(ofType type: String) -> [String] {
        Rules.problems(of: Rules.single("body", #""value_rule_arg": "a", "value_rule_type": \#(type)"#))
    }

    @Test func aRuleSetWithAHeadersRuleAndAURLRuleIsWellFormed() throws {
        let source = #"""
            {
                "headers": [{"key": "page_id", "value_rule_arg": "", "value_rule_type": "string_required"}],
                "url": [{"value_rule_arg": "\\b123\\b", "value_rule_type": "regex_required"}]
            }
            """#

        let ruleSet = try Rules.wellFormed(source)

        #expect(try ruleSet.rules == [
            Rule(group: .headers, key: "page_id", type: .stringRequired, argument: ""),
            Rule(group: .url, key: nil, type: .regexRequired, argument: #"\b123\b"#)
        ])
    }

    @Test func everyGroupAndEveryMemberOfARuleIsRead() throws {
        let source = #"""
            {
                "url": [{"value_rule_arg": "checked$", "value_rule_type": "regex_required"}],
                "parameters": [
                    {"key": "ticker", "desc": "Needs g.", "value_rule_arg": "g", "value_rule_type": "string_required"},
                    {
                        "key": "date", "desc": "A date.",
                        "value_rule_arg": "^\\d{2}/\\d{2}/\\d{4}$", "value_rule_type": "regex_optional"
                    }
                ],
                "headers": [{"key": "*", "value_rule_arg": "gold", "value_rule_type": "string_required"}],
                "body": [
                    {
                        "desc": "Needs an amount.",
                        "value_rule_arg": "\"amount\":\\s*\\d+", "value_rule_type": "regex_required"
                    }
                ]
            }
            """#
        let date = #"^\d{2}/\d{2}/\d{4}$"#
        let amount = #""amount":\s*\d+"#

        let ruleSet = try Rules.wellFormed(source)

        #expect(try ruleSet.rules == [
            Rule(group: .parameters, key: "ticker", type: .stringRequired, argument: "g", description: "Needs g."),
            Rule(group: .parameters, key: "date", type: .regexOptional, argument: date, description: "A date."),
            Rule(group: .headers, key: "*", type: .stringRequired, argument: "gold"),
            Rule(group: .body, key: nil, type: .regexRequired, argument: amount, description: "Needs an amount."),
            Rule(group: .url, key: nil, type: .regexRequired, argument: "checked$")
        ])
    }

    @Test func theSourceTextIsKeptExactlyAsItWasWritten() throws {
        let source = " \n{\"url\" :  [ {\"value_rule_type\":\"REGEX_required\",\t\"value_rule_arg\":\"a\"} ]}\n"

        #expect(try Rules.wellFormed(source).source == source)
    }

    @Test(arguments: [
        "{}",
        #"{"parameters": [], "url": []}"#,
        #"{"parameters": [], "headers": [], "body": [], "url": []}"#
    ])
    func aRuleSetWithoutRulesIsWellFormed(source: String) throws {
        #expect(try Rules.wellFormed(source).rules.isEmpty)
    }

    @Test func aRuleOfAKeyedGroupWithoutAKeyIsNotWellFormed() {
        let header = Rules.single("headers", string())
        let parameter = #"{"parameters": [{\#(string(others: #""key": "a", "#))}, {\#(string())}]}"#

        #expect(Rules.problems(of: header) == ["Rule 1 of the group 'headers' has no 'key'."])
        #expect(Rules.problems(of: parameter) == ["Rule 2 of the group 'parameters' has no 'key'."])
    }

    @Test func aRuleOfAnUnknownTypeIsNotWellFormed() {
        let members = #""key": "count", "value_rule_arg": "5", "value_rule_type": "number_required""#

        let problems = Rules.problems(of: Rules.single("parameters", members))

        #expect(problems.count == 1)
        #expect(problems.first?.contains("Rule 1 of the group 'parameters'") == true)
        #expect(problems.first?.contains("'number_required'") == true)
        #expect(problems.first?.contains("'string_required', 'regex_required', and 'regex_optional'") == true)
    }

    @Test func theTypeOfARuleIsReadInAnyLetterCase() throws {
        let types = try ["STRING_REQUIRED", "Regex_Required", "regex_OPTIONAL"].map { type in
            let source = Rules.single("body", #""value_rule_arg": "a", "value_rule_type": "\#(type)""#)
            return try Rules.wellFormed(source).rules.first?.type
        }

        #expect(types == [.stringRequired, .regexRequired, .regexOptional])
    }

    @Test func aTypeIsNotTrimmedAndIsNoOtherKindOfValue() {
        let padded = problems(ofType: #"" string_required""#)
        let number = problems(ofType: "5")
        let list = problems(ofType: #"["string_required"]"#)

        #expect(padded.first?.contains("' string_required'") == true)
        #expect(number.first?.contains("'5'") == true)
        #expect(list == ["Rule 1 of the group 'body' has a 'value_rule_type' that is not a text."])
    }

    @Test func aRuleWithoutAnArgumentOrWithoutATypeIsNotWellFormed() {
        let noArgument = Rules.single("body", #""value_rule_type": "string_required""#)
        let noType = Rules.single("parameters", #""key": "ticker", "value_rule_arg": "goog""#)

        #expect(Rules.problems(of: noArgument) == ["Rule 1 of the group 'body' has no 'value_rule_arg'."])
        #expect(Rules.problems(of: noType) == ["Rule 1 of the group 'parameters' has no 'value_rule_type'."])
        #expect(Rules.problems(of: Rules.single("headers", "")) == [
            "Rule 1 of the group 'headers' has no 'key'.",
            "Rule 1 of the group 'headers' has no 'value_rule_arg'.",
            "Rule 1 of the group 'headers' has no 'value_rule_type'."
        ])
    }

    @Test func aMemberThatIsNoGroupIsNotWellFormed() {
        let unknown = Rules.problems(of: #"{"cookies": [], "url": []}"#)
        let letterCase = Rules.problems(of: #"{"Parameters": []}"#)

        #expect(unknown.count == 1)
        #expect(unknown.first?.contains("'cookies'") == true)
        #expect(unknown.first?.contains("'parameters', 'headers', 'body', and 'url'") == true)
        #expect(letterCase.first?.contains("'Parameters'") == true)
    }

    @Test(arguments: [
        "not a rule set",
        #"{"parameters": [{"key": "ticker""#,
        "{'url': [{'value_rule_arg': 'a', 'value_rule_type': 'string_required'}]}",
        #"{"url": [{"value_rule_arg": 'a', "value_rule_type": "string_required"}]}"#,
        #"{"url": []} and more"#,
        "{url: []}",
        "",
        "   "
    ])
    func aTextThatIsNotJSONIsNotWellFormed(source: String) {
        let problems = Rules.problems(of: source)

        #expect(problems.count == 1)
        #expect(problems.first?.hasPrefix("The rule set is not valid JSON: ") == true)
    }

    @Test(arguments: [
        "[]",
        #"[{"value_rule_arg": "a", "value_rule_type": "string_required"}]"#,
        #""url""#,
        "7",
        "true",
        "null"
    ])
    func aRuleSetThatIsNoJSONObjectIsNotWellFormed(source: String) {
        #expect(Rules.problems(of: source) == ["The rule set is not a JSON object."])
    }

    @Test func aGroupThatIsNoArrayIsNotWellFormed() {
        #expect(Rules.problems(of: #"{"headers": {"key": "X-Tier"}}"#)
            == ["The group 'headers' is not an array of rules."])
        #expect(Rules.problems(of: #"{"url": "checked$"}"#) == ["The group 'url' is not an array of rules."])
        #expect(Rules.problems(of: #"{"body": null}"#) == ["The group 'body' is not an array of rules."])
    }

    @Test func anEntryOfAGroupThatIsNoObjectIsNotWellFormed() {
        let source = #"{"parameters": [{\#(string(others: #""key": "a", "#))}, "ticker", null, []]}"#

        #expect(Rules.problems(of: source) == [
            "Rule 2 of the group 'parameters' is not a JSON object.",
            "Rule 3 of the group 'parameters' is not a JSON object.",
            "Rule 4 of the group 'parameters' is not a JSON object."
        ])
    }

    @Test func aWholeNumberOrABooleanStandsForTheTextThatItIsWrittenAs() throws {
        let members = string("44", others: #""key": 7, "desc": true, "#)
        let ruleSet = try Rules.wellFormed(Rules.single("parameters", members))

        #expect(try ruleSet.rules == [
            Rule(group: .parameters, key: "7", type: .stringRequired, argument: "44", description: "true")
        ])
        #expect(try Rules.wellFormed(Rules.single("body", string("false"))).rules.first?.argument == "false")
    }

    @Test func aMemberThatIsNullCountsAsAbsent() throws {
        let description = try Rules.wellFormed(Rules.single("body", string(others: #""desc": null, "#)))

        #expect(description.rules.first?.description == nil)
        #expect(Rules.problems(of: Rules.single("body", string("null")))
            == ["Rule 1 of the group 'body' has no 'value_rule_arg'."])
        #expect(Rules.problems(of: Rules.single("headers", string(others: #""key": null, "#)))
            == ["Rule 1 of the group 'headers' has no 'key'."])
    }

    @Test func anObjectOrAnArrayIsNoText() {
        #expect(Rules.problems(of: Rules.single("body", string(#"{"a": 1}"#)))
            == ["Rule 1 of the group 'body' has a 'value_rule_arg' that is not a text."])
        #expect(Rules.problems(of: Rules.single("headers", string(others: #""key": ["a"], "#)))
            == ["Rule 1 of the group 'headers' has a 'key' that is not a text."])
        #expect(Rules.problems(of: Rules.single("body", string(others: #""desc": [], "#)))
            == ["Rule 1 of the group 'body' has a 'desc' that is not a text."])
    }

    @Test func otherMembersOfARuleMeanNothingAndAnArgumentCanBeEmpty() throws {
        let members = string(#""""#, others: #""key": "page_id", "comment": {"by": "me"}, "#)

        let ruleSet = try Rules.wellFormed(Rules.single("headers", members))

        #expect(try ruleSet.rules == [Rule(group: .headers, key: "page_id", type: .stringRequired, argument: "")])
    }

    @Test func aKeyMeansNothingInARuleOfTheBodyOrTheURL() throws {
        let withKey = string(others: #""key": "*", "#)
        let withOddKey = string(others: #""key": {"odd": true}, "#)

        #expect(try Rules.wellFormed(Rules.single("url", withKey)).rules
            == [Rule(group: .url, key: nil, type: .stringRequired, argument: "a")])
        #expect(try Rules.wellFormed(Rules.single("body", withKey)).rules
            == [Rule(group: .body, key: nil, type: .stringRequired, argument: "a")])
        #expect(try Rules.wellFormed(Rules.single("body", withOddKey)).rules
            == [Rule(group: .body, key: nil, type: .stringRequired, argument: "a")])
    }

    @Test func anExpressionThatDoesNotCompileIsNotWellFormedAndTheReasonNamesIt() {
        let broken = #""key": "ticker", "value_rule_arg": "([a-z", "value_rule_type": "regex_required""#
        let reversed = #""value_rule_arg": "a{2,1}", "value_rule_type": "regex_optional""#

        let required = Rules.problems(of: Rules.single("parameters", broken))
        let optional = Rules.problems(of: Rules.single("body", reversed))

        #expect(required.count == 1)
        #expect(required.first?.contains("Rule 1 of the group 'parameters'") == true)
        #expect(required.first?.contains("'([a-z'") == true)
        #expect(required.first?.contains("not a regular expression") == true)
        #expect(optional.first?.contains("'a{2,1}'") == true)
    }

    @Test func theArgumentOfAStringRuleNeedNotBeAnExpression() throws {
        let ruleSet = try Rules.wellFormed(Rules.single("body", string(#""([a-z""#)))

        #expect(ruleSet.rules.first?.argument == "([a-z")
        #expect(ruleSet.rules.first?.expression == nil)
    }

    @Test func theExpressionOfARegexRuleIsCompiledWhenTheRuleSetIsRead() throws {
        let source = Rules.single("url", #""value_rule_arg": "\\b123\\b", "value_rule_type": "regex_required""#)

        let rule = try #require(Rules.wellFormed(source).rules.first)

        #expect(rule.expression?.pattern == #"\b123\b"#)
        #expect(rule.isSatisfied(by: ["customer/123/orders"]))
        #expect(rule.isSatisfied(by: ["customer/1234/orders"]) == false)
    }

    @Test func everyFaultIsReported() {
        let source = #"""
            {
                "cookies": [],
                "headers": [{"value_rule_arg": "gold", "value_rule_type": "string_required"}],
                "parameters": [
                    {"key": "ticker", "value_rule_arg": "goog", "value_rule_type": "string_required"},
                    {"key": "count", "value_rule_arg": "5", "value_rule_type": "number_required"},
                    {"key": "id", "value_rule_arg": "([a-z", "value_rule_type": "regex_required"}
                ],
                "url": {}
            }
            """#

        let problems = Rules.problems(of: source)

        #expect(problems.count == 5)
        #expect(problems.first?.contains("'cookies'") == true)
        #expect(problems.contains { problem in
            problem.hasPrefix("Rule 2 of the group 'parameters' has the 'value_rule_type' 'number_required'.")
        })
        #expect(problems.contains { $0.hasPrefix("Rule 3 of the group 'parameters' has the 'value_rule_arg' '([a-z'") })
        #expect(problems.contains("Rule 1 of the group 'headers' has no 'key'."))
        #expect(problems.contains("The group 'url' is not an array of rules."))
    }
}
