import DeviceMockeyLib
import Foundation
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
            // The storage could not save the definitions, or it could not drop the picks. The failure says why.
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

    @Test func aStoreThatIsGivenNoStorage() async throws {
        let store = try DefinitionStore()

        #expect(await store.definitions == Definitions.empty)
    }

    @Test func customStorage() async throws {
        var storage = AppStorage()
        let record = Data("a record of picks".utf8)

        try storage.save(Sample.small())
        storage.savePickRecord(record)
        let kept = storage.loadPickRecord()
        storage.savePickRecord(nil)

        #expect(try storage.load() == Sample.small())
        #expect(kept == record)
        #expect(storage.loadPickRecord() == nil)
        let store = try DefinitionStore(storage: AppStorage())
        try await store.importDocument(Fixture.small.data)
        #expect(try await store.definitions == Sample.small())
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

    /// Returns a store with file storage for the file of the tests, after it imported the definitions of the tests of
    /// "Applying a plan". Their default plan puts `Customers` and `Orders` into static mode without a delay,
    /// with the default scenarios `gold` and `ok`.
    private func storeWithAFile() async throws -> DefinitionStore {
        let store = try DefinitionStore(storage: FileDefinitionStorage(fileURL: storageFile))
        try await store.importDocument(DefinitionsDocument.data(for: definitionsWithPlans()))
        return store
    }

    /// Returns the services of a store that starts with file storage for the file of the tests, as an app has
    /// them when it starts again.
    private func servicesAfterARelaunch() async throws -> [Service] {
        try await DefinitionStore(storage: FileDefinitionStorage(fileURL: storageFile)).definitions.services
    }

    @Test func pickingASetting() async throws {
        let store = try await storeWithAFile()
        let current = await store.definitions
        let serviceID = current.services[0].id
        let scenarioID = current.services[0].scenarios[0].id
        #expect(try current.services == Planned.goldServices())

        // The default scenario, which answers in static mode.
        try await store.pickDefaultScenario(scenarioID, for: serviceID)

        // The response mode.
        try await store.pickResponseMode(.static, for: serviceID)

        // The delay of a response in milliseconds.
        let service = try await store.pickDelay(milliseconds: 500, for: serviceID)

        #expect(try service == Planned.customers(mode: .static, delay: 500, defaultScenario: "silver"))
        #expect(await store.definitions.services.first == service)
        #expect(await store.definitions.services.dropFirst() == current.services.dropFirst())
        #expect(try await servicesAfterARelaunch() == [service] + current.services.dropFirst())
    }

    @Test func pickingAPlan() async throws {
        let store = try await storeWithAFile()
        let planID = try #require(await store.definitions.plans.first { $0.name == "Mixed" }).id

        let report = try await store.pickPlan(named: "Error path")
        try await store.pickPlan(planID)

        let picked = try [
            Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold"),
            Planned.orders(mode: .static, delay: 0, defaultScenario: "failed"),
            Planned.billing(mode: .static, delay: 30)
        ]
        #expect(try report.plan == Planned.errorPath())
        #expect(report.skippedItems.isEmpty)
        #expect(await store.definitions.services == picked)
        #expect(try await servicesAfterARelaunch() == picked)
    }

    @Test func readingThePicks() async throws {
        let store = try await storeWithAFile()
        let serviceID = await store.definitions.services[0].id
        let ordersID = await store.definitions.services[1].id
        try await store.pickDelay(milliseconds: 500, for: serviceID)
        try await store.pickResponseMode(.dynamic, for: ordersID)
        var shown = [Int]()

        let picks = await store.picks

        if let picked = picks.settings[serviceID], let delay = picked.delayMillis {
            // A delay was picked for the service.
            print(delay)
            shown.append(delay)
        }

        let current = await store.definitions
        let pickedServices = picks.settings.keys.compactMap { current.service($0) }

        try await store.applyPlan(named: "Error path")
        #expect(shown == [500])
        #expect(picks.isEmpty == false)
        #expect(picks.settings[serviceID]?.responseMode == nil)
        #expect(picks.settings[serviceID]?.defaultScenarioID == nil)
        #expect(picks.settings[ordersID]?.responseMode == .dynamic)
        #expect(Set(pickedServices.map(\.name)) == ["Customers", "Orders"])
        #expect(await store.picks == picks)
        #expect(await store.definitions.services.first?.delayMillis == 0)
    }

    @Test func takingThePicksBack() async throws {
        let store = try await storeWithAFile()
        let imported = await store.definitions
        try await store.pickPlan(named: "Error path")
        try await store.pickDelay(milliseconds: 500, for: imported.services[0].id)

        let current = try await store.resetPicks()

        #expect(current == imported)
        #expect(await store.definitions == imported)
        #expect(try await servicesAfterARelaunch() == imported.services)
    }

    @Test func picksAndPlans() async throws {
        let store = try await storeWithAFile()
        let serviceID = await store.definitions.services[0].id
        try await store.pickDelay(milliseconds: 500, for: serviceID)

        try await store.applyPlan(named: "Error path")
        let applied = await store.definitions.services
        let relaunched = try DefinitionStore(storage: FileDefinitionStorage(fileURL: storageFile))
        let afterTheLaunch = await relaunched.definitions.services
        try await relaunched.applyPlan(named: "Error path")
        let afterThePlan = await relaunched.definitions.services
        try await relaunched.resetPicks()

        #expect(try applied.first == Planned.customers(mode: .proxy, delay: 0, defaultScenario: "gold"))
        #expect(try afterTheLaunch.first == Planned.customers(mode: .static, delay: 500, defaultScenario: "gold"))
        #expect(try afterTheLaunch.dropFirst() == Planned.goldServices().dropFirst())
        #expect(afterThePlan == applied)
        #expect(await relaunched.definitions.services == applied)
    }

    /// Picks a default scenario with the code of "A pick that fails", and returns what was printed.
    private func shownForAPick(
        of scenarioID: ScenarioID,
        for serviceID: ServiceID,
        in store: DefinitionStore
    ) async throws -> [String] {
        var shown = [String]()
        do {
            try await store.pickDefaultScenario(scenarioID, for: serviceID)
        } catch let missing as ServiceNotFound {
            // No service of the current definitions has the identifier.
            print(missing)
            shown.append("\(missing)")
        } catch let missing as ScenarioNotFound {
            // The service has no scenario with the identifier. Only one of its own scenarios can be picked.
            print(missing)
            shown.append("\(missing)")
        } catch let failure as StorageFailure {
            // The pick could not be saved. The failure says why.
            print(failure)
            shown.append("\(failure)")
        }
        return shown
    }

    @Test func aPickThatFails() async throws {
        let store = try await storeWithAFile()
        let before = await store.definitions
        let serviceID = before.services[0].id
        let scenarioID = before.services[0].scenarios[0].id

        let noService = try await shownForAPick(of: scenarioID, for: .named("svc-gone"), in: store)
        let noScenario = try await shownForAPick(of: .named("scn-gone"), for: serviceID, in: store)
        let picked = try await shownForAPick(of: scenarioID, for: serviceID, in: store)
        let noPlan = await #expect(throws: PlanNotFound.self) {
            try await store.pickPlan(named: "Silver path")
        }

        #expect(noService == ["No service has the identifier svc-gone."])
        #expect(noScenario == ["The service has no scenario with the identifier scn-gone."])
        #expect(picked.isEmpty)
        #expect(noPlan?.description == "No plan has the name 'Silver path'.")
        #expect(await store.definitions.services.dropFirst() == before.services.dropFirst())
        #expect(await store.definitions.services.first?.defaultScenarioID == scenarioID)
    }
}

/// The custom storage that "Where the definitions are kept" shows.
private struct AppStorage: DefinitionStorage {
    private var definitions = Definitions.empty
    private var pickRecord: Data?

    func load() -> Definitions {
        definitions
    }

    mutating func save(_ definitions: Definitions) {
        self.definitions = definitions
    }

    // The record of picks is bytes that the storage does not read. `nil` means to keep no record.
    func loadPickRecord() -> Data? {
        pickRecord
    }

    mutating func savePickRecord(_ record: Data?) {
        pickRecord = record
    }
}
