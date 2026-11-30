import Foundation
import MockeyReduxKit
import Testing

/// The code of `README.md`, so that it compiles and does what the README says. When one of the two changes,
/// the other has to follow.
struct ReadmeTests {
    private let directory: TemporaryDirectory
    private let exportedFile: URL

    private var storageFile: URL {
        directory.file("Mockey/definitions.json")
    }

    init() throws {
        directory = try TemporaryDirectory()
        exportedFile = directory.file("definitions.json")
        try Fixture.small.data.write(to: exportedFile)
    }

    @Test func importingADefinitionsDocument() async throws {
        // The app chooses the file in which the definitions are kept.
        let storage = FileDefinitionStorage(fileURL: storageFile)
        let store = try DefinitionStore(storage: storage)

        // Take in the document that a Mockey Redux server exported.
        let document = try Data(contentsOf: exportedFile)
        let imported = try await store.importDocument(document)

        // Read the current definitions, at any time and from any task.
        let current = await store.definitions

        for service in current.services {
            print(service.name, service.mockURL, service.scenarios.map(\.name))
        }

        #expect(try imported == Sample.small())
        #expect(current == imported)
        #expect(try FileDefinitionStorage(fileURL: storageFile).load() == Sample.small())
    }

    @Test func aDocumentThatIsRefused() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.small()))
        let document = Data.newerFormat

        do {
            try await store.importDocument(document)
        } catch let fault as DocumentFault {
            // The document was refused. The fault says what is wrong with it.
            print(fault)
        } catch let failure as StorageFailure {
            // The definitions could not be saved. The failure says why.
            print(failure)
        }

        #expect(try await store.definitions == Sample.small())
    }

    @Test func theFaultThatTheReadmeShows() throws {
        let scenarios = #"{"id": "a", "name": "A"}, {"id": "b", "name": "B"}, {"id": "c", "name": "C", "weight": 1}"#

        let fault = try refusal(of: Document.withService(#""scenarios": [\#(scenarios)]"#))

        let shown = """
            The document has the member 'services[0].scenarios[2].weight', \
            which a definitions document does not have.
            """
        #expect(fault.description == shown)
    }

    @Test func aStoreWithoutAStorage() async throws {
        let store = try DefinitionStore()

        #expect(await store.definitions == Definitions.empty)
    }

    /// Handles a request for the URL with the code of "Answering a request", and returns the result.
    private func answer(for url: URL, with store: DefinitionStore) async throws -> HandledRequest {
        let engine = MockeyEngine(store: store)

        // A request needs a URL. It is a GET request without headers and without a body unless it says otherwise.
        let request = MockRequest(url: url)
        let result = try await engine.handle(request)

        switch result.answer {
        case .response(let response):
            // A scenario answered, or the engine itself with the status 404.
            print(response.statusCode, response.headers, response.body)
        case .forward(let realURL):
            // The engine does not answer this request, which is meant for a real service.
            print(result.outcome, realURL)
        }

        return result
    }

    @Test func answeringARequest() async throws {
        let gold = try Mock.scenario("gold", body: #"{"tier":"gold"}"#)
        let customers = try Mock.service(
            "Customers", realURLs: ["https://api.example.com/customers/{id}"], scenarios: [gold]
        )
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: [customers])))

        let answered = try await answer(for: .of("https://api.example.com/customers/7"), with: store)
        let unanswered = try await answer(for: .of("https://api.example.com/orders?page=2"), with: store)

        #expect(answered.outcome == .scenarioServed)
        #expect(answered.response == MockResponse(statusCode: 200, body: Data(#"{"tier":"gold"}"#.utf8)))
        #expect(answered.forwardURL == nil)
        #expect(unanswered.outcome == .noServiceMatched)
        #expect(unanswered.response == nil)
        #expect(unanswered.forwardURL == "https://api.example.com/orders?page=2")
    }

    @Test func aRequestThatStatesAMethodHeadersAndABody() throws {
        let url = try URL.of("https://api.example.com/customers")
        let headers = [Header(name: "Content-Type", value: "application/json")]
        let body = Data(#"{"name":"Jane"}"#.utf8)

        let request = MockRequest(url: url, method: "POST", headers: headers, body: body)

        #expect(request.method == "POST")
        #expect(request.headers == headers)
        #expect(request.body == body)
        #expect(MockRequest(url: url) == MockRequest(url: url, method: "GET", headers: [], body: Data()))
    }

    @Test func theResultOfARequest() async throws {
        let error = try Mock.scenario("error", status: 500)
        let known = try Mock.scenario("known", criterion: .containing("known"))
        let api = "https://api.example.com"
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: [
            Mock.service("Customers", realURLs: ["\(api)/customers/{id}"], scenarios: [Mock.scenario("gold")]),
            Mock.service(
                "Invoices",
                realURLs: ["\(api)/invoices"],
                mode: .dynamic,
                scenarios: [known, error],
                errorScenario: "error"
            ),
            Mock.service("Orders", realURLs: ["\(api)/orders"], mode: .dynamic, scenarios: [known]),
            Mock.service("Payments", realURLs: ["\(api)/payments"], mode: .proxy, scenarios: [Mock.scenario("paid")])
        ])))
        let engine = MockeyEngine(store: store)

        let served = try await engine.handle(.to("\(api)/customers/7?expand=orders"))
        let failed = try await engine.handle(.to("\(api)/invoices"))
        let unmatched = try await engine.handle(.to("\(api)/orders"))
        let forwarded = try await engine.handle(.to("\(api)/payments"))
        let unknown = try await engine.handle(.to("\(api)/refunds"))

        #expect(served.outcome == .scenarioServed)
        #expect(served.target == "\(api)/customers/7")
        #expect(served.service?.name == "Customers")
        #expect(served.responseMode == .static)
        #expect(served.scenario?.name == "gold")
        #expect(served.explanation == nil)
        #expect(failed.outcome == .errorScenarioServed)
        #expect(failed.response?.statusCode == 500)
        #expect(unmatched.outcome == .noScenarioMatched)
        #expect(unmatched.response?.statusCode == 404)
        #expect(unmatched.explanation?.isEmpty == false)
        #expect(forwarded.outcome == .serviceForwards)
        #expect(forwarded.forwardURL == "\(api)/payments")
        #expect(unknown.outcome == .noServiceMatched)
        #expect(unknown.forwardURL == "\(api)/refunds")
    }

    /// The definitions of the tests of "Applying a plan": the services `Customers`, `Orders`, and `Billing`,
    /// and three plans. `Gold path`, which is the default plan, and `Error path` name `Customers` and
    /// `Orders`. `Mixed` names `Billing`, a service that the definitions do not hold, and a scenario that
    /// `Orders` does not have.
    private func definitionsWithPlans() throws -> Definitions {
        let mixed = try Mock.plan("Mixed", items: [
            PlanItem(serviceName: "Billing", responseMode: .static, delayMillis: 30),
            PlanItem(serviceName: "Shipping", scenarioName: "ok"),
            PlanItem(serviceName: "Orders", scenarioName: "late", responseMode: .static)
        ])
        return try Planned.definitions(
            plans: [Planned.goldPath(), Planned.errorPath(), mixed],
            defaultPlan: "plan-gold"
        )
    }

    @Test func applyingAPlan() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(definitionsWithPlans()))
        let engine = MockeyEngine(store: store)
        let current = await store.definitions
        let planID = current.plans[0].id
        let customers = try MockRequest.to("https://api.example.com/customers/7")
        let orders = try MockRequest.to("https://api.example.com/orders")
        #expect(try await engine.handle(customers).response?.body == Data("gold".utf8))

        // By name, without regard to letter case and to the whitespace around the name.
        let report = try await store.applyPlan(named: "Error path")
        let failed = try await engine.handle(orders)
        let forwarded = try await engine.handle(customers)

        // By identifier.
        try await store.applyPlan(planID)

        #expect(try report.plan == Planned.errorPath())
        #expect(report.skippedItems.isEmpty)
        #expect(report.unresolvedScenarios.isEmpty)
        #expect(failed.response?.statusCode == 500)
        #expect(forwarded.outcome == .serviceForwards)
        #expect(forwarded.response == nil)
        #expect(try await engine.handle(customers).response?.body == Data("gold".utf8))
        #expect(try await store.definitions.services == Planned.goldServices())
    }

    @Test func theReportOfAPlan() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(definitionsWithPlans()))
        let report = try await store.applyPlan(named: "Mixed")

        for item in report.skippedItems {
            // No service has the name that the item states, so the item was skipped.
            print(item.serviceName)
        }
        for unresolved in report.unresolvedScenarios {
            // The service has no scenario of that name. It got the response mode and the delay of its item,
            // and it kept its default scenario.
            print(unresolved.serviceName, unresolved.scenarioName)
        }

        #expect(report.plan.name == "Mixed")
        #expect(report.skippedItems.map(\.serviceName) == ["Shipping"])
        #expect(report.unresolvedScenarios.map(\.serviceName) == ["Orders"])
        #expect(report.unresolvedScenarios.map(\.scenarioName) == ["late"])
        let orders = try #require(await store.definitions.services.first { $0.name == "Orders" })
        #expect(try orders == Planned.orders(mode: .static, delay: 0, defaultScenario: "ok"))
        #expect(try await store.definitions.services.last == Planned.billing(mode: .static, delay: 30))
    }

    @Test func aPlanThatDoesNotExist() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(definitionsWithPlans()))
        let before = await store.definitions
        var shown = [String]()

        do {
            try await store.applyPlan(named: "Silver path")
        } catch {
            // The error states the name or the identifier that no plan has.
            print(error)
            shown.append("\(error)")
        }

        #expect(shown == ["No plan has the name 'Silver path'."])
        #expect(await store.definitions == before)
    }

    @Test func theDefaultPlan() async throws {
        let stated = try definitionsWithPlans()
        let document = try DefinitionsDocument.data(for: stated)
        let store = try DefinitionStore(storage: FileDefinitionStorage(fileURL: storageFile))
        let imported = try await store.importDocument(document)
        try await store.applyPlan(named: "Error path")
        try await store.applyPlan(named: "Mixed")
        #expect(try await store.definitions.services.prefix(2) != Planned.goldServices().prefix(2))

        if let defaultPlanID = await store.definitions.settings.defaultPlanID {
            try await store.applyPlan(defaultPlanID)
        }

        let billing = try Planned.billing(mode: .static, delay: 30)
        #expect(try imported.services == Planned.goldServices())
        #expect(try DefinitionsDocument.definitions(from: document) == stated)
        #expect(try stated.services == Planned.services().services)
        #expect(try await store.definitions.services == Planned.goldServices().prefix(2) + [billing])
        #expect(try FileDefinitionStorage(fileURL: storageFile).load() == stated)
        let relaunched = try DefinitionStore(storage: FileDefinitionStorage(fileURL: storageFile))
        #expect(await relaunched.definitions == imported)
    }
}
