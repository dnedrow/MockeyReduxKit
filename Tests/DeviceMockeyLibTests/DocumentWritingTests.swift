import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of the requirements "Writing a definitions document" and "Equal definitions give the same
/// text".
struct DocumentWritingTests {
    @Test func definitionsWithoutContentAreWrittenAsTheFormatVersionAlone() throws {
        let document = try DefinitionsDocument.data(for: .empty)

        #expect(try canonicalJSON(of: document) == #"{"formatVersion":1}"#)
    }

    @Test func aMemberAtItsDefaultValueIsLeftOut() throws {
        let scenario = try Scenario(id: .named("scn-ok"), name: "ok")
        let service = try Service(id: .named("svc-orders"), name: "Orders", mockURL: "orders", scenarios: [scenario])
        let proxy = OutboundProxy(url: "http://proxy.example.com:3128")
        let definitions = Definitions(services: [service], settings: Settings(outboundProxy: proxy))

        let document = try DefinitionsDocument.data(for: definitions)

        let expected = """
            {"formatVersion":1,\
            "services":[{"id":"svc-orders","mockUrl":"orders","name":"Orders",\
            "scenarios":[{"id":"scn-ok","name":"ok"}]}],\
            "settings":{"outboundProxy":{"url":"http://proxy.example.com:3128"}}}
            """
        #expect(try canonicalJSON(of: document) == expected)
    }

    @Test(arguments: Fixture.allCases)
    func definitionsAreReadBackAsTheyWereWritten(fixture: Fixture) throws {
        let definitions = try DefinitionsDocument.definitions(from: fixture.data)

        let document = try DefinitionsDocument.data(for: definitions)

        #expect(try DefinitionsDocument.definitions(from: document) == definitions)
    }

    @Test func definitionsWithEveryAttributeAtAnotherValueThanItsDefaultAreReadBackAsTheyWereWritten() throws {
        let definitions = try Sample.full()

        let document = try DefinitionsDocument.data(for: definitions)

        #expect(try DefinitionsDocument.definitions(from: document) == definitions)
    }

    @Test(arguments: Fixture.allCases)
    func theDocumentHasTheMembersAndTheValuesThatMockeyReduxWrites(fixture: Fixture) throws {
        let definitions = try DefinitionsDocument.definitions(from: fixture.data)

        let document = try DefinitionsDocument.data(for: definitions)

        #expect(try canonicalJSON(of: document) == canonicalJSON(of: fixture.data))
    }

    @Test func writingTheSameDefinitionsTwiceGivesTheSameBytes() throws {
        let first = try DefinitionsDocument.data(for: Sample.full())
        let second = try DefinitionsDocument.data(for: Sample.full())

        #expect(first == second)
    }

    @Test func equalDefinitionsGiveTheSameBytesWhateverTheOrderOfTheMembersThatTheyWereReadFrom() throws {
        let reordered = """
            {"settings": {"outboundProxy": {"enabled": true, "url": "http://proxy.example.com:3128"}},
             "plans": [{"items": [{"responseMode": "static", "scenarioName": "ok", "serviceName": "Orders"}],
                        "name": "All static", "id": "plan-static"}],
             "services": [{"defaultScenarioId": "scn-ok", "mockUrl": "orders", "name": "Orders", "id": "svc-orders",
                           "scenarios": [{"responseBody": "fine", "name": "ok", "id": "scn-ok"}]}]}
            """
        let definitions = try definitions(of: reordered)

        #expect(try definitions == Sample.small())
        #expect(try DefinitionsDocument.data(for: definitions) == DefinitionsDocument.data(for: Sample.small()))
    }

    @Test func theDocumentIsTextInLinesThatEndsWithALineFeed() throws {
        let document = try DefinitionsDocument.data(for: Sample.full())

        let text = try #require(String(bytes: document, encoding: .utf8))
        #expect(text.hasSuffix("}\n"))
        #expect(text.contains(#""mockUrl" : "customer/{id}""#))
        #expect(text.split(separator: "\n").count > 50)
    }
}

/// Returns the JSON text in a form without whitespace and with the members of every object in alphabetical
/// order, so that two documents with the same members and values give the same text.
private func canonicalJSON(of document: Data) throws -> String {
    let value = try JSONSerialization.jsonObject(with: document)
    let canonical = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .withoutEscapingSlashes])
    return try #require(String(bytes: canonical, encoding: .utf8))
}
