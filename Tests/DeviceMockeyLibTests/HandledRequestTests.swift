@testable import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Outcome of a handled request" and "What the result names" of the specification
/// `request-handling`, and two scenarios that need a whole request to be handled: "URL rule sees the URL
/// before twisting" of `rule-sets`, and "The query string is not rewritten" of `request-routing`. The cases
/// follow `RequestHandlingTest` of Mockey Redux.
struct HandledRequestTests {
    @Test func aScenarioThatAnswersInStaticModeIsServed() throws {
        let gold = try Mock.scenario("gold", body: "gold")
        let silver = try Mock.scenario("silver", body: "silver")
        let service = try Handled.customers(scenarios: [silver, gold], defaultScenario: "gold")

        let result = try Definitions(services: [service]).handled("https://api.example.com/customers/1")

        #expect(result.outcome == .scenarioServed)
        #expect(result.answer == .response(MockResponse(statusCode: 200, body: Data("gold".utf8))))
        #expect(result.response == MockResponse(statusCode: 200, body: Data("gold".utf8)))
    }

    @Test func aScenarioThatMatchesInDynamicModeIsServed() throws {
        let definitions = try Definitions(services: [Handled.orders()])

        let result = try definitions.handled("https://api.example.com/orders?q=known")

        #expect(result.outcome == .scenarioServed)
        #expect(try result.scenario == Handled.known())
        #expect(try result.response?.text == "known")
    }

    @Test func anErrorScenarioAnswersWhenNoScenarioMatches() throws {
        let error = try Mock.scenario("error", body: "service error", status: 500)
        let definitions = try Definitions(services: [Handled.orders(and: [error], errorScenario: "error")])

        let result = try definitions.handled(Handled.unmatchedOrder)

        #expect(result.outcome == .errorScenarioServed)
        #expect(result.response == MockResponse(statusCode: 500, body: Data("service error".utf8)))
    }

    @Test func anErrorScenarioThatMatchesTheRequestIsServedAsAnyOtherScenario() throws {
        let error = try Mock.scenario("error", body: "service error", status: 500, criterion: .containing("failure"))
        let definitions = try Definitions(services: [Handled.orders(and: [error], errorScenario: "error")])

        let result = try definitions.handled("https://api.example.com/orders?q=failure")

        #expect(result.outcome == .scenarioServed)
        #expect(result.scenario == error)
        #expect(result.response?.statusCode == 500)
    }

    @Test func theEngineAnswersWithTheStatus404WhenNoScenarioMatchesAndNoErrorScenarioCounts() throws {
        let definitions = try Definitions(services: [Handled.orders()])

        let result = try definitions.handled(Handled.unmatchedOrder)

        #expect(result.outcome == .noScenarioMatched)
        #expect(result.response?.statusCode == 404)
        #expect(result.response?.headers == [Header(name: "Content-Type", value: "text/plain; charset=utf-8")])
    }

    @Test func aResultHoldsAResponseOrAURLToForwardToAndNeverBoth() throws {
        let error = try Mock.scenario("error", status: 500)
        let invoices = try Mock.service(
            "Invoices",
            realURLs: ["https://api.example.com/invoices"],
            mode: .dynamic,
            scenarios: [Handled.known(), error],
            errorScenario: "error"
        )
        let payments = try Mock.service(
            "Payments", realURLs: ["https://api.example.com/payments"], mode: .proxy, scenarios: [Mock.scenario("paid")]
        )
        let customers = try Handled.customers(scenarios: [Mock.scenario("gold")])
        let definitions = try Definitions(services: [customers, Handled.orders(), invoices, payments])

        let results = try [
            "https://api.example.com/customers/1",
            "https://api.example.com/invoices",
            Handled.unmatchedOrder,
            "https://api.example.com/payments",
            "https://api.example.com/refunds"
        ].map { try definitions.handled($0) }

        #expect(results.map(\.outcome) == [
            .scenarioServed, .errorScenarioServed, .noScenarioMatched, .serviceForwards, .noServiceMatched
        ])
        #expect(results.map { $0.response != nil } == [true, true, true, false, false])
        #expect(results.map { $0.forwardURL != nil } == [false, false, false, true, true])
    }

    @Test func theResultNamesTheTargetTheServiceTheModeAndTheScenario() throws {
        let gold = try Mock.scenario("gold", body: "gold")
        let service = try Handled.customers(scenarios: [Mock.scenario("silver"), gold], defaultScenario: "gold")

        let result = try Definitions(services: [service]).handled("https://api.example.com/customers/7?expand=orders")

        #expect(result.target == "https://api.example.com/customers/7")
        #expect(result.service == service)
        #expect(result.service?.name == "Customers")
        #expect(result.responseMode == .static)
        #expect(result.scenario == gold)
        #expect(result.scenario?.name == "gold")
    }

    @Test func theResultNamesTheUniversalErrorScenarioOfAnotherService() throws {
        let error = try Mock.scenario("error", body: "universal error", status: 503)
        let customers = try Handled.customers(scenarios: [error])
        let universal = ScenarioReference(serviceID: customers.id, scenarioID: error.id)
        let settings = Settings(universalErrorScenario: universal)
        let definitions = try Definitions(services: [customers, Handled.orders()], settings: settings)

        let result = try definitions.handled(Handled.unmatchedOrder)

        #expect(result.outcome == .errorScenarioServed)
        #expect(result.service?.name == "Orders")
        #expect(result.responseMode == .dynamic)
        #expect(result.scenario == error)
        #expect(result.response == MockResponse(statusCode: 503, body: Data("universal error".utf8)))
    }

    @Test func theResultOfTheBuiltInResponseNamesTheServiceAndNoScenario() throws {
        let definitions = try Definitions(services: [Handled.orders()])

        let result = try definitions.handled(Handled.unmatchedOrder)

        #expect(result.target == "https://api.example.com/orders")
        #expect(result.service?.name == "Orders")
        #expect(result.responseMode == .dynamic)
        #expect(result.scenario == nil)
    }

    @Test func theResultStatesTheTargetAfterTwisting() throws {
        let definitions = try Mock.twisting(["qa1": "qa2"])

        let result = try definitions.handled("http://qa1.example.com/orders")

        #expect(result.target == "http://qa2.example.com/orders")
    }

    @Test func aServiceIsLookedUpForTheTargetAfterTwisting() throws {
        let second = try Mock.service(
            "Second", realURLs: ["http://qa2.example.com/orders"], scenarios: [Mock.scenario("second")]
        )
        let first = try Mock.service(
            "First", realURLs: ["http://qa1.example.com/orders"], scenarios: [Mock.scenario("first")]
        )
        let definitions = try Mock.twisting(["qa1": "qa2"], services: [first, second])

        let result = try definitions.handled("http://qa1.example.com/orders")

        #expect(result.service == second)
        #expect(result.scenario?.name == "second")
    }

    @Test func aURLRuleSeesTheURLBeforeTwisting() throws {
        let asWritten = try Rules.source(["url": [Rules.string("qa1")]])
        let asTwisted = try Rules.source(["url": [Rules.string("qa2")]])
        let before = try Mock.scenario("before", criterion: .rules(source: asWritten))
        let after = try Mock.scenario("after", criterion: .rules(source: asTwisted))
        let service = try Mock.service(
            "Orders", realURLs: ["http://qa2.example.com/orders"], mode: .dynamic, scenarios: [after, before]
        )
        let definitions = try Mock.twisting(["qa1": "qa2"], services: [service])

        let result = try definitions.handled("http://qa1.example.com/orders")

        #expect(result.target == "http://qa2.example.com/orders")
        #expect(result.outcome == .scenarioServed)
        #expect(result.scenario == before)
    }

    @Test func theQueryStringIsNotRewritten() throws {
        let environment = try Mock.scenario("environment", criterion: .containing("env=qa1"))
        let service = try Mock.service(
            "Orders", realURLs: ["http://api.example.com/orders"], mode: .dynamic, scenarios: [environment]
        )
        let request = "http://api.example.com/orders?env=qa1"

        let unknown = try Mock.twisting(["qa1": "qa2"]).handled(request)
        let known = try Mock.twisting(["qa1": "qa2"], services: [service]).handled(request)

        #expect(unknown.target == "http://api.example.com/orders")
        #expect(unknown.forwardURL == "http://api.example.com/orders?env=qa1")
        #expect(known.target == "http://api.example.com/orders")
        #expect(known.scenario == environment)
    }
}
