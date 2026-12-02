@testable import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Explanation of a result without a scenario" of the specification `request-handling`.
struct HandlingExplanationTests {
    @Test func theExplanationOfTheBuiltInResponseNamesTheServiceAndIsTheTextOfTheBody() throws {
        let definitions = try Definitions(services: [Handled.orders()])

        let result = try definitions.handled(Handled.unmatchedOrder)

        let explanation = "No scenario of the service 'Orders' matches the request, and no error scenario is defined: "
            + "the service has none, and there is no universal error scenario."
        #expect(result.explanation == explanation)
        #expect(try result.response?.text == explanation)
    }

    @Test func theExplanationOfARequestThatNoServiceMatchesNamesTheTarget() throws {
        let result = try Definitions.empty.handled("https://api.example.com/v1/customers")

        #expect(result.explanation == "No service matches the target 'https://api.example.com/v1/customers'.")
    }

    @Test func theExplanationOfARequestThatNoServiceMatchesNamesTheTargetAfterTwisting() throws {
        let result = try Mock.twisting(["qa1": "qa2"]).handled("http://qa1.example.com/orders?page=2")

        #expect(result.explanation == "No service matches the target 'http://qa2.example.com/orders'.")
    }

    @Test func theExplanationOfAServiceInProxyModeSaysThatItIsInProxyMode() throws {
        let service = try Handled.customers(mode: .proxy, scenarios: [Mock.scenario("gold")])

        let result = try Definitions(services: [service]).handled("https://api.example.com/customers/7")

        #expect(result.explanation == "The service 'Customers' is in proxy mode, so no scenario answers its requests.")
    }

    @Test(arguments: [ResponseMode.static, .dynamic])
    func theExplanationOfAServiceWithoutScenariosSaysThatItHasNone(mode: ResponseMode) throws {
        let service = try Handled.customers(mode: mode)

        let result = try Definitions(services: [service]).handled("https://api.example.com/customers/7")

        #expect(result.explanation == "The service 'Customers' has no scenario, so it is handled in proxy mode.")
    }

    @Test func aServiceInProxyModeWithoutScenariosIsExplainedByItsMode() throws {
        let service = try Handled.customers(mode: .proxy)

        let result = try Definitions(services: [service]).handled("https://api.example.com/customers/7")

        #expect(result.explanation == "The service 'Customers' is in proxy mode, so no scenario answers its requests.")
    }

    @Test func aResultWithAScenarioCarriesNoExplanation() throws {
        let error = try Mock.scenario("error", status: 500)
        let definitions = try Definitions(services: [
            Handled.customers(scenarios: [Mock.scenario("gold")]),
            Handled.orders(and: [error], errorScenario: "error")
        ])

        let inStaticMode = try definitions.handled("https://api.example.com/customers/7")
        let inDynamicMode = try definitions.handled("https://api.example.com/orders?q=known")
        let withErrorScenario = try definitions.handled(Handled.unmatchedOrder)

        #expect(inStaticMode.scenario != nil)
        #expect(inStaticMode.explanation == nil)
        #expect(inDynamicMode.scenario != nil)
        #expect(inDynamicMode.explanation == nil)
        #expect(withErrorScenario.outcome == .errorScenarioServed)
        #expect(withErrorScenario.explanation == nil)
    }

    @Test func everyResultWithoutAScenarioCarriesAnExplanation() throws {
        let definitions = try Definitions(services: [
            Handled.orders(),
            Handled.customers(mode: .proxy, scenarios: [Mock.scenario("gold")]),
            Mock.service("Invoices", realURLs: ["https://api.example.com/invoices"])
        ])

        let results = try [
            Handled.unmatchedOrder,
            "https://api.example.com/customers/7",
            "https://api.example.com/invoices",
            "https://api.example.com/refunds"
        ].map { try definitions.handled($0) }

        #expect(results.map(\.outcome) == [.noScenarioMatched, .serviceForwards, .serviceForwards, .noServiceMatched])
        #expect(results.allSatisfy { $0.scenario == nil && $0.explanation?.isEmpty == false })
    }
}
