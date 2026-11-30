/// The rule sets of definitions, read once: the match criterion of every scenario whose criterion is a rule
/// set. One value of this type belongs to one value of the definitions: after a change to them, a new one is
/// needed.
///
/// A stored rule set need not be well formed, because definitions come from elsewhere, such as an import. A
/// rule set that is not well formed is never satisfied.
struct RuleSets {
    private let readings: [String: RuleSetReading]

    /// Reads the rule sets of the definitions.
    init(_ definitions: Definitions) {
        let sources = definitions.services.flatMap { $0.scenarios.compactMap(\.ruleSetSource) }
        readings = Dictionary(sources.map { ($0, RuleSetReading($0)) }) { first, _ in first }
    }

    /// Returns the match criterion of the scenario as it was read, or `nil` for a scenario whose criterion is
    /// no rule set. A rule set that the definitions of this value do not hold is read when it is asked for.
    func criterion(of scenario: Scenario) -> RuleSetReading? {
        scenario.ruleSetSource.map { readings[$0] ?? RuleSetReading($0) }
    }
}

extension Scenario {
    /// The text of the rule set that is the match criterion of the scenario, or `nil` when the criterion is no
    /// rule set.
    fileprivate var ruleSetSource: String? {
        if case .rules(let source) = matchCriterion {
            source
        } else {
            nil
        }
    }
}
