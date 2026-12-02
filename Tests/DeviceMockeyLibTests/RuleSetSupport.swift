@testable import DeviceMockeyLib
import Foundation
import Testing

/// Rule sets for tests: the members of rules, and the JSON texts that hold them.
enum Rules {
    /// The members of one rule.
    typealias Members = [String: String]

    /// Returns the members of a rule of the given type.
    static func rule(_ type: String, _ argument: String, key: String? = nil, desc: String? = nil) -> Members {
        var members = ["value_rule_type": type, "value_rule_arg": argument]
        members["key"] = key
        members["desc"] = desc
        return members
    }

    /// Returns the members of a `string_required` rule.
    static func string(_ argument: String, key: String? = nil, desc: String? = nil) -> Members {
        rule("string_required", argument, key: key, desc: desc)
    }

    /// Returns the members of a `regex_required` rule.
    static func required(_ expression: String, key: String? = nil) -> Members {
        rule("regex_required", expression, key: key)
    }

    /// Returns the members of a `regex_optional` rule.
    static func optional(_ expression: String, key: String? = nil) -> Members {
        rule("regex_optional", expression, key: key)
    }

    /// Returns the JSON text of a rule set with the given groups of rules.
    static func source(_ groups: KeyValuePairs<String, [Members]>) throws -> String {
        let object = Dictionary(groups.map { ($0.key, $0.value) }) { first, _ in first }
        let json = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        return try #require(String(data: json, encoding: .utf8))
    }

    /// Returns the rule set with the given groups of rules, which a test knows to be well formed.
    static func ruleSet(_ groups: KeyValuePairs<String, [Members]>) throws -> RuleSet {
        try wellFormed(source(groups))
    }

    /// Returns the rule set that the text is, which a test knows to be well formed.
    static func wellFormed(_ source: String) throws -> RuleSet {
        try #require(RuleSetReading(source).ruleSet, "The rule set is not well formed: \(problems(of: source))")
    }

    /// Returns what is wrong with the text as a rule set. A well-formed rule set has no problems.
    static func problems(of source: String) -> [String] {
        if case .notWellFormed(let problems) = RuleSetReading(source) {
            problems
        } else {
            []
        }
    }

    /// Returns the JSON text of a rule set with one rule in the group, whose JSON object has the members.
    static func single(_ group: String, _ members: String) -> String {
        #"{"\#(group)": [{\#(members)}]}"#
    }
}

extension RequestContent {
    /// The `Content-Type` header of a body that is a URL-encoded form.
    static let formHeader = Header(name: "Content-Type", value: "application/x-www-form-urlencoded")

    /// Returns what is evaluated of a request for the URL, with the text of a body in UTF-8.
    static func of(
        _ url: String = "https://api.example.com/customer/123",
        method: String = "GET",
        headers: [Header] = [],
        body: String = ""
    ) throws -> RequestContent {
        try RequestContent(.to(url, method: method, headers: headers, body: body))
    }

    /// Returns what is evaluated of a request whose body is a URL-encoded form with the given fields.
    static func form(_ fields: String, url: String = "https://api.example.com/customer/123") throws -> RequestContent {
        try of(url, method: "POST", headers: [formHeader], body: fields)
    }
}
