import DeviceMockeyLib
import Foundation
import Testing

/// Reads the JSON text as a definitions document.
func definitions(of json: String) throws(DocumentFault) -> Definitions {
    try DefinitionsDocument.definitions(from: Data(json.utf8))
}

/// Returns the fault with which the JSON text is refused as a definitions document.
func refusal(of json: String) throws -> DocumentFault {
    try #require(throws: DocumentFault.self) {
        try DefinitionsDocument.definitions(from: Data(json.utf8))
    }
}

/// Definitions documents that hold one definition, for tests that look at one member.
enum Document {
    /// Returns a document whose only service has the given members besides the ones that it must have.
    static func withService(_ members: String) -> String {
        #"{"services": [{"id": "svc-1", "name": "Customers", "mockUrl": "customer/{id}", \#(members)}]}"#
    }

    /// Returns a document whose only service has the given scenario and no other.
    static func withScenario(_ scenario: String) -> String {
        withService(#""scenarios": [\#(scenario)]"#)
    }

    /// Returns a document whose only scenario has the given members besides the ones that it must have.
    static func withScenarioMembers(_ members: String) -> String {
        withScenario(#"{"id": "scn-1", "name": "gold", \#(members)}"#)
    }

    /// Returns a document whose only scenario has the given match criterion.
    static func withCriterion(_ criterion: String) -> String {
        withScenarioMembers(#""matchCriterion": \#(criterion)"#)
    }

    /// Returns a document whose only plan has the given members besides the ones that it must have.
    static func withPlanMembers(_ members: String) -> String {
        #"{"plans": [{"id": "plan-1", "name": "Gold path", \#(members)}]}"#
    }

    /// Returns a document whose only twist configuration has the given pairs.
    static func withPairs(_ pairs: String) -> String {
        #"{"twists": [{"id": "twist-1", "name": "to-qa2", "pairs": [\#(pairs)]}]}"#
    }

    /// Returns a document whose settings have the given members.
    static func withSettings(_ members: String) -> String {
        #"{"settings": {\#(members)}}"#
    }
}

extension Definitions {
    /// The only scenario of the only service, for a test that reads one of the documents of `Document`.
    var onlyScenario: Scenario {
        get throws {
            let service = try #require(services.first)
            #expect(services.count == 1)
            #expect(service.scenarios.count == 1)
            return try #require(service.scenarios.first)
        }
    }
}

extension DocumentFault {
    /// The path of the member whose value the document cannot have, or `nil` for any other fault.
    var invalidValuePath: String? {
        if case .invalidValue(let path, _) = self {
            path
        } else {
            nil
        }
    }

    /// Whether the fault says that the text is not JSON.
    var isNotJSON: Bool {
        if case .notJSON = self {
            true
        } else {
            false
        }
    }
}
