/// The URL patterns of the services of definitions, compiled once. A table belongs to one value of the
/// definitions: after a change to them, a new table is needed.
///
/// A target can reach a service through the mock URL pattern of the service and through each of its real URLs,
/// which are patterns as well.
struct RoutingTable {
    private let entries: [Entry]

    /// Compiles the URL patterns of the services of the definitions.
    init(_ definitions: Definitions) {
        entries = definitions.services.map { service in
            Entry(service: service, patterns: ([service.mockURL] + service.realURLs).map { URLPattern($0) })
        }
    }

    /// Returns the services that the target can reach, in the order of the definitions. A service that the
    /// target reaches through several of its patterns is a candidate once, through the most specific of them.
    ///
    /// Only an absolute target is looked up: any other target has no candidate.
    func candidates(for target: Target) -> [Candidate] {
        guard target.isAbsolute else {
            return []
        }
        return entries.compactMap { $0.candidate(for: target) }
    }

    /// Returns the service that a request for the target goes to: the most specific of the candidates. Returns
    /// `nil` when the target reaches no service.
    func route(_ target: Target) -> Candidate? {
        candidates(for: target).mostSpecific
    }

    /// A service with its compiled patterns.
    private struct Entry {
        let service: Service
        let patterns: [URLPattern]

        /// Returns the service as a candidate for the target, through the most specific of its patterns
        /// that match, or `nil` when none of them matches.
        func candidate(for target: Target) -> Candidate? {
            patterns.compactMap { pattern in
                pattern.match(target).map { variables in
                    Candidate(
                        service: service,
                        variables: variables,
                        variableCount: pattern.variableCount,
                        literalLength: pattern.literalLength
                    )
                }
            }.mostSpecific
        }
    }
}

/// A service that a target can reach.
struct Candidate {
    /// The service.
    let service: Service

    /// The values that the pattern yields through which the target reaches the service.
    let variables: [URLPattern.Variable]

    /// How many variables that pattern has.
    let variableCount: Int

    /// How many characters of that pattern are literal text.
    let literalLength: Int
}

extension Sequence<Candidate> {
    /// The candidate whose pattern is the most specific: the one with the fewest variables, among those the
    /// one with the most literal characters, and among those the first of the sequence. For the candidates of
    /// a routing table, the first is the one whose service comes first in the definitions.
    var mostSpecific: Candidate? {
        self.min { ($0.variableCount, -$0.literalLength) < ($1.variableCount, -$1.literalLength) }
    }
}
