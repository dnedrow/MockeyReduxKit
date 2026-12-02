import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Handling a request in process", "Requests are handled under the current definitions",
/// and "Handling a request changes no definitions" of the specification `request-handling`. The tests use an
/// engine as an app does: through what the package makes public.
struct MockeyEngineTests {
    /// The real URL of the service `Customers`.
    private static let customersURL = "https://api.example.com/customers/{id}"

    /// Returns an engine for a store that holds the given services.
    private func engine(for services: [Service]) throws -> MockeyEngine {
        try MockeyEngine(store: DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: services))))
    }

    /// Returns a definitions document in which the static-mode service `Customers` answers with the body.
    private static func document(answering body: String) throws -> Data {
        let scenario = try Mock.scenario("plan", body: body)
        let service = try Mock.service("Customers", realURLs: [customersURL], scenarios: [scenario])
        return try DefinitionsDocument.data(for: Definitions(services: [service]))
    }

    @Test func aStaticScenarioAnswersInProcess() async throws {
        let headers = [
            Header(name: "Content-Type", value: "application/json"),
            Header(name: "Set-Cookie", value: "a=1"),
            Header(name: "Set-Cookie", value: "b=2")
        ]
        let body = #"{"plan":"gold"}"#
        let gold = try Mock.scenario("gold", body: body, status: 201, headers: headers)
        let engine = try engine(for: [Mock.service("Customers", realURLs: [Self.customersURL], scenarios: [gold])])
        let request = try MockRequest(url: .of("https://api.example.com/customers/1"), method: "GET")

        let result = try await engine.handle(request)

        #expect(result.outcome == .scenarioServed)
        #expect(result.response == MockResponse(statusCode: 201, headers: headers, body: Data(body.utf8)))
        #expect(result.forwardURL == nil)
    }

    @Test func aRequestWithOnlyAURLIsHandledAsAGETRequestWithoutHeadersAndWithoutABody() async throws {
        let url = try URL.of("https://api.example.com/customers/7")
        let onURL = try Rules.source(["url": [Rules.string("customers"), Rules.string("api")]])
        let onHeader = try Rules.source([
            "headers": [Rules.required(".", key: "Accept"), Rules.string("text", key: "Accept")]
        ])
        let onBody = try Rules.source(["body": [Rules.required("."), Rules.string("text")]])
        let scenarios = try [
            Mock.scenario("plain", criterion: .containing("7"), method: "GET"),
            Mock.scenario("posted", criterion: .rules(source: onURL), method: "POST"),
            Mock.scenario("with header", criterion: .rules(source: onHeader)),
            Mock.scenario("with body", criterion: .rules(source: onBody))
        ]
        let service = try Mock.service("Customers", realURLs: [Self.customersURL], mode: .dynamic, scenarios: scenarios)
        let engine = try engine(for: [service])
        let accept = Header(name: "Accept", value: "text/plain")

        let onlyURL = try await engine.handle(MockRequest(url: url))
        let posted = try await engine.handle(MockRequest(url: url, method: "POST"))
        let withAccept = try await engine.handle(MockRequest(url: url, headers: [accept]))
        let withText = try await engine.handle(MockRequest(url: url, body: Data("text".utf8)))
        let spelledOut = try await engine.handle(MockRequest(url: url, method: "GET", headers: [], body: Data()))

        #expect(onlyURL.scenario?.name == "plain")
        #expect(posted.scenario?.name == "posted")
        #expect(withAccept.scenario?.name == "with header")
        #expect(withText.scenario?.name == "with body")
        #expect(onlyURL == spelledOut)
    }

    @Test func aRequestAfterAnImportIsHandledUnderTheDefinitionsOfTheDocument() async throws {
        let store = try DefinitionStore()
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to("https://api.example.com/customers/1")
        try await store.importDocument(Self.document(answering: "silver"))
        #expect(try await engine.handle(request).response?.text == "silver")

        try await store.importDocument(Self.document(answering: "gold"))

        #expect(try await engine.handle(request).response?.text == "gold")
    }

    @Test func anImportThatDoesNotTakeEffectLeavesTheAnswersAsTheyWere() async throws {
        let store = try DefinitionStore()
        let engine = MockeyEngine(store: store)
        let request = try MockRequest.to("https://api.example.com/customers/1")
        try await store.importDocument(Self.document(answering: "silver"))

        await #expect(throws: DocumentFault.self) {
            try await store.importDocument(.newerFormat)
        }

        #expect(try await engine.handle(request).response?.text == "silver")
    }

    @Test func everyEngineOfAStoreHandlesRequestsUnderTheDefinitionsOfAnImport() async throws {
        let store = try DefinitionStore()
        let early = MockeyEngine(store: store)
        let request = try MockRequest.to("https://api.example.com/customers/1")
        #expect(try await early.handle(request).outcome == .noServiceMatched)

        try await store.importDocument(Self.document(answering: "gold"))
        let late = MockeyEngine(store: store)

        #expect(try await early.handle(request).response?.text == "gold")
        #expect(try await late.handle(request).response?.text == "gold")
    }

    @Test func aStoreWithoutDefinitionsMatchesNoService() async throws {
        let engine = try MockeyEngine(store: DefinitionStore())

        let result = try await engine.handle(.to("https://api.example.com/customers/1"))

        #expect(result.outcome == .noServiceMatched)
        #expect(result.response == nil)
    }

    @Test func aRequestForAnUnknownURLChangesNoDefinitionsAndSavesNothing() async throws {
        let storage = try RecordingStorage(holding: Sample.small())
        let store = try DefinitionStore(storage: storage)
        let before = await store.definitions
        let engine = MockeyEngine(store: store)

        let result = try await engine.handle(.to("https://api.example.com/v1/customers?active=true"))

        #expect(result.outcome == .noServiceMatched)
        #expect(result.response == nil)
        #expect(await store.definitions == before)
        #expect(await store.definitions.services == before.services)
        #expect(storage.saves.isEmpty)
        #expect(storage.held == before)
    }

    @Test func requestsOfEveryOutcomeChangeNoDefinitionsAndSaveNothing() async throws {
        let error = try Mock.scenario("error", status: 500)
        let known = try Mock.scenario("known", criterion: .containing("known"))
        let api = "https://api.example.com"
        let definitions = try Definitions(services: [
            Mock.service("Customers", realURLs: [Self.customersURL], scenarios: [Mock.scenario("gold")]),
            Mock.service("Orders", realURLs: ["\(api)/orders"], mode: .dynamic, scenarios: [known]),
            Mock.service(
                "Invoices",
                realURLs: ["\(api)/invoices"],
                mode: .dynamic,
                scenarios: [known, error],
                errorScenario: "error"
            ),
            Mock.service("Payments", realURLs: ["\(api)/payments"], mode: .proxy, scenarios: [Mock.scenario("paid")])
        ])
        let storage = RecordingStorage(holding: definitions)
        let store = try DefinitionStore(storage: storage)
        let engine = MockeyEngine(store: store)
        let outcomes: KeyValuePairs<String, HandledRequest.Outcome> = [
            "customers/1": .scenarioServed,
            "orders": .noScenarioMatched,
            "invoices": .errorScenarioServed,
            "payments": .serviceForwards,
            "refunds": .noServiceMatched
        ]

        for (path, outcome) in outcomes {
            #expect(try await engine.handle(.to("\(api)/\(path)")).outcome == outcome)
        }

        #expect(await store.definitions == definitions)
        #expect(storage.saves.isEmpty)
        #expect(storage.held == definitions)
    }
}
