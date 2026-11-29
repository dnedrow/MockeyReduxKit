import Foundation

/// A scenario that matches a request in dynamic mode, and the score of the match.
struct ScenarioMatch: Equatable {
    /// The scenario.
    let scenario: Scenario

    /// How well the scenario matches: of several matches, the one with the highest score answers.
    let score: Int
}

/// Finds the scenario of a service that answers a request in dynamic mode.
enum ScenarioMatching {
    /// Returns the scenario of the service that answers the request in dynamic mode: the best of the scenarios
    /// that match the request. Returns `nil` when no scenario matches.
    static func bestMatch(
        of service: Service,
        variables: [URLPattern.Variable],
        request: RequestContent,
        ruleSets: RuleSets
    ) -> Scenario? {
        best(of: matches(of: service, variables: variables, request: request, ruleSets: ruleSets))?.scenario
    }

    /// Returns the scenarios of the service that match the request in dynamic mode, in the order of the
    /// service. The variables are the values that routing captured for the variables of the URL pattern
    /// through which the request reaches the service.
    ///
    /// Only a scenario that is eligible can match: one whose method restriction admits the method of the
    /// request. An eligible scenario matches when the request meets its match criterion:
    ///
    /// - A text criterion is met when the evaluation text of the request contains the text, without regard to
    ///   letter case. The score is the length of the text without the whitespace around it.
    /// - A rule set is met when the request satisfies it. The score is the number of rules that the request
    ///   satisfies, in all groups of the rule set. A rule set that is not well formed is never satisfied.
    /// - A scenario without a criterion never matches.
    static func matches(
        of service: Service,
        variables: [URLPattern.Variable],
        request: RequestContent,
        ruleSets: RuleSets
    ) -> [ScenarioMatch] {
        lazy var text = evaluationText(variables: variables, request: request).lowercased()
        return service.scenarios.filter { $0.admits(request.method) }.compactMap { scenario in
            let score: Int? = switch scenario.matchCriterion {
            case .none:
                nil
            case .text(let criterion):
                text.holds(criterion.rawValue.lowercased()) ? score(of: criterion) : nil
            case .rules:
                ruleScore(of: scenario, request: request, ruleSets: ruleSets)
            }
            return score.map { ScenarioMatch(scenario: scenario, score: $0) }
        }
    }

    /// Returns the match that answers, or `nil` when there is no match: the one with the highest score. Of the
    /// matches with that score, it is the one whose scenario has the name that sorts first without regard to
    /// letter case, and of those with the same name the first one.
    static func best(of matches: [ScenarioMatch]) -> ScenarioMatch? {
        matches.min { one, other in
            if one.score != other.score {
                return one.score > other.score
            }
            let name = one.scenario.name.lowercased().utf16
            return name.lexicographicallyPrecedes(other.scenario.name.lowercased().utf16)
        }
    }

    /// Returns the text in which the text criteria of scenarios are looked for. It holds these parts of the
    /// request, one after the other and with nothing between them:
    ///
    /// 1. The values that the variables of the URL pattern have for the request, in their order.
    /// 2. The parameters of the query string as the request has them, in its order, with `&` between one
    ///    parameter and the next. An empty parameter, such as the one between the two `&` of `a=1&&b=2`, is
    ///    left out.
    /// 3. The body, unless it holds nothing but whitespace. The fields of a URL-encoded form are part of the
    ///    body.
    ///
    /// The text is then decoded as form data is: a `+` stands for a space, and a percent escape for a byte of
    /// UTF-8 text. The literal text of the URL pattern is no part of the evaluation text, and neither are the
    /// headers.
    static func evaluationText(variables: [URLPattern.Variable], request: RequestContent) -> String {
        let values = variables.map(\.value).joined()
        let parameters = (request.query ?? "").parts(separatedBy: "&").filter { $0.isEmpty == false }
        return (values + parameters.joined(separator: "&") + (request.bodyText ?? "")).formDecoded
    }

    /// Returns the score of a match with the text criterion: the number of its UTF-16 code units without the
    /// whitespace around it, as Mockey Redux counts it.
    private static func score(of criterion: NonBlankText) -> Int {
        criterion.rawValue.trimmingSpaceAndControl.utf16.count
    }

    /// Returns the score of the scenario when the request satisfies the rule set that is its criterion, and
    /// `nil` when it does not.
    private static func ruleScore(of scenario: Scenario, request: RequestContent, ruleSets: RuleSets) -> Int? {
        guard let evaluation = ruleSets.criterion(of: scenario)?.evaluate(request), evaluation.isSatisfied else {
            return nil
        }
        return evaluation.satisfiedRuleCount
    }
}

extension Scenario {
    /// Returns whether the scenario is eligible for a request with the method: whether it has no method
    /// restriction, the restriction `*`, or a restriction that is the method in any letter case.
    func admits(_ method: String) -> Bool {
        let restriction = (methodRestriction ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return restriction.isEmpty || restriction == "*" || restriction.equalsIgnoringCase(method)
    }
}
