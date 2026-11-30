import Foundation

/// What evaluating a rule set against a request gave.
struct RuleSetEvaluation: Equatable {
    /// Whether the request satisfies the rule set.
    let isSatisfied: Bool

    /// The number of rules that the request satisfies, in all groups, also in those that are not satisfied as
    /// a whole.
    let satisfiedRuleCount: Int

    /// The rules that the request does not satisfy, in the order of the rule set.
    let failedRules: [Rule]

    /// The evaluation of a rule set that is never satisfied: no rule of it is counted, and none has failed.
    static let neverSatisfied = RuleSetEvaluation(isSatisfied: false, satisfiedRuleCount: 0, failedRules: [])
}

extension RuleSet {
    /// Evaluates the rule set against a request.
    ///
    /// A group is satisfied when the request satisfies every rule of it. The rule set is satisfied when at
    /// least one of its groups is, where only a group with a rule counts. A rule set without a rule is
    /// therefore never satisfied.
    func evaluate(_ request: RequestContent) -> RuleSetEvaluation {
        var satisfiedRuleCount = 0
        var failedRules = [Rule]()
        for rule in rules {
            if rule.isSatisfied(by: request) {
                satisfiedRuleCount += 1
            } else {
                failedRules.append(rule)
            }
        }
        let groups = Set(rules.map(\.group))
        return RuleSetEvaluation(
            isSatisfied: groups.contains { group in failedRules.contains { $0.group == group } == false },
            satisfiedRuleCount: satisfiedRuleCount,
            failedRules: failedRules
        )
    }
}

extension RuleSetReading {
    /// Evaluates what was read of a rule set against a request. A rule set that is not well formed is never
    /// satisfied.
    func evaluate(_ request: RequestContent) -> RuleSetEvaluation {
        ruleSet?.evaluate(request) ?? .neverSatisfied
    }
}

extension Rule {
    /// Returns whether the request satisfies the rule: whether the values that the rule evaluates do.
    func isSatisfied(by request: RequestContent) -> Bool {
        isSatisfied(by: values(of: request))
    }

    /// Returns the values of the request that the rule evaluates.
    ///
    /// - A rule of `parameters` evaluates the values of the query parameters and form fields whose name is the
    ///   key of the rule, in any letter case. With the key `*` it evaluates the values of all of them.
    /// - A rule of `headers` evaluates the values of the headers in the same way. It sees every header of the
    ///   request.
    /// - A rule of `body` evaluates the body as text. A body that holds nothing but whitespace is no value.
    /// - A rule of `url` evaluates the URL of the request as it is written, without its query string.
    func values(of request: RequestContent) -> [String] {
        switch group {
        case .parameters:
            request.parameters.filter { evaluates($0.name) }.map(\.value)
        case .headers:
            request.headers.filter { evaluates($0.name) }.map(\.value)
        case .body:
            request.bodyText.map { [$0] } ?? []
        case .url:
            [request.url]
        }
    }

    /// Returns whether the values satisfy the rule.
    ///
    /// - `string_required`: a value contains the argument, without regard to letter case and to whitespace
    ///   around the argument. An empty argument asks for no more than a value.
    /// - `regex_required`: the expression is found in a value.
    /// - `regex_optional`: there is no value, or the expression is found in a value.
    func isSatisfied(by values: [String]) -> Bool {
        switch type {
        case .stringRequired:
            let wanted = wantedText.lowercased()
            return values.contains { $0.lowercased().holds(wanted) }
        case .regexRequired:
            return values.contains(where: finds)
        case .regexOptional:
            return values.isEmpty || values.contains(where: finds)
        }
    }

    /// The text that a `string_required` rule looks for: its argument without the whitespace around it.
    var wantedText: String {
        argument.trimmingSpaceAndControl
    }

    /// Returns whether the rule evaluates the parameter or the header with the given name.
    private func evaluates(_ name: String) -> Bool {
        guard let key else {
            return false
        }
        return key == Self.wildcard || name.equalsIgnoringCase(key)
    }

    /// Returns whether the expression of the rule is found in the value.
    private func finds(in value: String) -> Bool {
        guard let expression else {
            return false
        }
        return expression.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)) != nil
    }

    /// The key that stands for every parameter or every header.
    private static let wildcard = "*"
}
