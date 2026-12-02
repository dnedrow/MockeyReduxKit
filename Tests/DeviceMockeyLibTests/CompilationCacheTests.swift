@testable import DeviceMockeyLib
import Foundation
import Testing

/// What an engine keeps of the definitions that it compiled: the definitions of one revision of a store are
/// compiled once. A compilation is told from another by the regular expression that it made of a rule.
struct CompilationCacheTests {
    private let scenario: Scenario
    private let definitions: Definitions

    init() throws {
        let numbered = try Rules.source(["url": [Rules.required(#"orders/\d+"#)]])
        scenario = try Mock.scenario("numbered", criterion: .rules(source: numbered))
        let orders = "https://api.example.com/orders/{id}"
        definitions = try Definitions(services: [
            Mock.service("Orders", realURLs: [orders], mode: .dynamic, scenarios: [scenario])
        ])
    }

    /// Returns the regular expression that the compilation made of the rule of the scenario.
    private func expression(of compiled: CompiledDefinitions) throws -> NSRegularExpression {
        try #require(compiled.ruleSets.criterion(of: scenario)?.ruleSet?.rules.first?.expression)
    }

    @Test func theDefinitionsOfARevisionAreCompiledOnce() throws {
        var cache = CompilationCache()
        let snapshot = DefinitionsSnapshot(revision: 3, definitions: definitions)

        let first = cache.compiled(for: snapshot)
        let second = cache.compiled(for: snapshot)

        #expect(first.definitions == definitions)
        #expect(try expression(of: first) === expression(of: second))
    }

    @Test func theDefinitionsOfAnotherRevisionAreCompiledAnew() throws {
        var cache = CompilationCache()
        let first = cache.compiled(for: DefinitionsSnapshot(revision: 3, definitions: definitions))

        let second = cache.compiled(for: DefinitionsSnapshot(revision: 4, definitions: definitions))

        #expect(try expression(of: second) !== expression(of: first))
    }

    @Test func aCompilationAnswersWithTheDefinitionsOfItsSnapshot() throws {
        var cache = CompilationCache()
        let request = try MockRequest.to("https://api.example.com/orders/7")
        let filled = cache.compiled(for: DefinitionsSnapshot(revision: 0, definitions: definitions))

        let emptied = cache.compiled(for: DefinitionsSnapshot(revision: 1, definitions: .empty))

        #expect(filled.handling(of: request).result.scenario == scenario)
        #expect(emptied.definitions == .empty)
        #expect(emptied.handling(of: request).result.outcome == .noServiceMatched)
    }
}
