@testable import DeviceMockeyLib
import Foundation
import Testing

/// The first four scenarios of "Requests that the engine does not answer" of the specification
/// `request-handling`, the scenario of "A request that no service matches" of `request-routing`, and the
/// scenarios of "The mode in which a service is handled" of `scenario-responses`. The cases of a service in
/// proxy mode and of a service without scenarios follow `RequestHandlingTest` of Mockey Redux, which forwards
/// such a request. The time that a result is held back is checked here as a number, and `ResponseDelayTests`
/// measures it.
struct UnansweredRequestTests {
    @Test func aServiceInProxyModeForwardsItsRequests() throws {
        let service = try Handled.customers(mode: .proxy, scenarios: [Mock.scenario("gold")])

        let result = try Definitions(services: [service]).handled("https://api.example.com/customers/7?expand=orders")

        #expect(result.response == nil)
        #expect(result.outcome == .serviceForwards)
        #expect(result.forwardURL == "https://api.example.com/customers/7?expand=orders")
        #expect(result.answer == .forward(to: "https://api.example.com/customers/7?expand=orders"))
        #expect(result.service == service)
        #expect(result.responseMode == .proxy)
    }

    @Test func aServiceWithoutScenariosForwardsItsRequests() throws {
        let service = try Mock.service("Orders", realURLs: [Handled.ordersURL])

        let result = try Definitions(services: [service]).handled("https://api.example.com/orders")

        #expect(result.response == nil)
        #expect(result.outcome == .serviceForwards)
        #expect(result.responseMode == .proxy)
        #expect(result.forwardURL == "https://api.example.com/orders")
        #expect(result.service == service)
    }

    @Test(arguments: [ResponseMode.static, .dynamic, .proxy])
    func aServiceWithoutScenariosIsHandledInProxyModeWhateverItsModeIs(mode: ResponseMode) throws {
        let service = try Mock.service("Orders", realURLs: [Handled.ordersURL], mode: mode)

        let result = try Definitions(services: [service]).handled("https://api.example.com/orders")

        #expect(result.responseMode == .proxy)
        #expect(result.outcome == .serviceForwards)
    }

    @Test func noScenarioOfAServiceInProxyModeAnswers() throws {
        let service = try Mock.service(
            "Orders",
            realURLs: [Handled.ordersURL],
            mode: .proxy,
            scenarios: [Handled.known()],
            defaultScenario: "known",
            errorScenario: "known"
        )

        let result = try Definitions(services: [service]).handled("https://api.example.com/orders?q=known")

        #expect(result.scenario == nil)
        #expect(result.response == nil)
        #expect(result.outcome == .serviceForwards)
        #expect(result.responseMode == .proxy)
    }

    @Test func aURLThatNoServiceMatchesIsNotAnswered() throws {
        let customers = try Handled.customers(scenarios: [Mock.scenario("gold")])
        let definitions = try Definitions(services: [customers, Handled.orders()])

        let result = try definitions.handled("https://api.example.com/v1/customers?active=true")

        #expect(result.response == nil)
        #expect(result.outcome == .noServiceMatched)
        #expect(result.forwardURL == "https://api.example.com/v1/customers?active=true")
        #expect(result.target == "https://api.example.com/v1/customers")
        #expect(result.service == nil)
        #expect(result.responseMode == nil)
        #expect(result.scenario == nil)
    }

    @Test func aRequestThatNoServiceMatchesIsNotAnsweredByAnErrorScenario() throws {
        let error = try Mock.scenario("error", body: "universal error", status: 503)
        let customers = try Handled.customers(scenarios: [error])
        let universal = ScenarioReference(serviceID: customers.id, scenarioID: error.id)
        let definitions = Definitions(services: [customers], settings: Settings(universalErrorScenario: universal))

        let result = try definitions.handled("https://api.example.com/v1/customers?active=true")

        #expect(result.response == nil)
        #expect(result.scenario == nil)
        #expect(result.outcome == .noServiceMatched)
    }

    @Test func theTwistedTargetIsTheURLToForwardTo() throws {
        let result = try Mock.twisting(["qa1": "qa2"]).handled("http://qa1.example.com/orders?page=2")

        #expect(result.outcome == .noServiceMatched)
        #expect(result.forwardURL == "http://qa2.example.com/orders?page=2")
    }

    @Test func theURLToForwardToHasNoQuestionMarkWithoutAQueryString() throws {
        let withoutQuery = try Definitions.empty.handled("https://api.example.com/v1/customers")
        let withEmptyQuery = try Definitions.empty.handled("https://api.example.com/v1/customers?")
        let withFragment = try Definitions.empty.handled("https://api.example.com/v1/customers?active=true#top")

        #expect(withoutQuery.forwardURL == "https://api.example.com/v1/customers")
        #expect(withEmptyQuery.forwardURL == "https://api.example.com/v1/customers?")
        #expect(withFragment.forwardURL == "https://api.example.com/v1/customers?active=true")
    }

    @Test func aTargetThatIsNotAbsoluteMatchesNoService() throws {
        let service = try Mock.service("Customers", mockURL: "customer/{id}", scenarios: [Mock.scenario("gold")])
        let definitions = Definitions(services: [service])

        let relative = try definitions.handled("customer/7")
        let otherScheme = try definitions.handled("ftp://api.example.com/customer/7")

        #expect(relative.outcome == .noServiceMatched)
        #expect(relative.forwardURL == "customer/7")
        #expect(otherScheme.outcome == .noServiceMatched)
    }

    @Test func aRequestThatIsNotAnsweredIsHeldBackForNoTime() throws {
        let slow = try Handled.customers(mode: .proxy, delay: 5_000, scenarios: [Mock.scenario("gold", delay: 5_000)])
        let empty = try Mock.service("Orders", realURLs: [Handled.ordersURL], delay: 5_000)
        let definitions = Definitions(services: [slow, empty])

        #expect(try definitions.handling(of: "https://api.example.com/customers/7").delayMillis == 0)
        #expect(try definitions.handling(of: "https://api.example.com/orders").delayMillis == 0)
        #expect(try definitions.handling(of: "https://api.example.com/refunds").delayMillis == 0)
    }

    @Test func aResponseIsHeldBackForTheDelayOfItsScenarioOrOfItsService() throws {
        let error = try Mock.scenario("error", status: 500, delay: 300)
        let invoices = try Mock.service(
            "Invoices",
            realURLs: ["https://api.example.com/invoices"],
            mode: .dynamic,
            delay: 100,
            scenarios: [Handled.known()]
        )
        let definitions = try Definitions(services: [
            Handled.customers(delay: 100, scenarios: [Mock.scenario("gold", delay: 500)]),
            Handled.orders(delay: 100, and: [error], errorScenario: "error"),
            invoices
        ])

        #expect(try definitions.handling(of: "https://api.example.com/customers/7").delayMillis == 500)
        #expect(try definitions.handling(of: "https://api.example.com/orders?q=known").delayMillis == 100)
        #expect(try definitions.handling(of: Handled.unmatchedOrder).delayMillis == 300)
        #expect(try definitions.handling(of: "https://api.example.com/invoices").delayMillis == 100)
    }
}
