@testable import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Evaluation text for text criteria" of the specification `scenario-responses`, with the
/// cases of `ScenarioMatchingTest` of Mockey Redux.
struct EvaluationTextTests {
    private let quotes = "https://api.example.com/quotes"

    /// Returns the evaluation text of a request with the given query string, body, and values of variables.
    private func evaluationText(
        query: String? = nil,
        body: String = "",
        variables: KeyValuePairs<String, String> = [:]
    ) throws -> String {
        let request = try MockRequest.to(query.map { "\(quotes)?\($0)" } ?? quotes, body: body)
        return ScenarioMatching.evaluationText(
            variables: variables.map { URLPattern.Variable(name: $0.key, value: $0.value) },
            request: RequestContent(request)
        )
    }

    /// Returns whether a scenario with the text criterion matches a request that reaches a dynamic-mode
    /// service through its real URL.
    private func matches(
        _ criterion: String,
        _ request: MockRequest,
        realURL: String = "https://api.example.com/quotes"
    ) throws -> Bool {
        let scenario = try Mock.scenario("criterion", criterion: .containing(criterion))
        let service = try Mock.service("Quotes", realURLs: [realURL], mode: .dynamic, scenarios: [scenario])
        let definitions = Definitions(services: [service])
        let content = RequestContent(request)
        let candidate = try #require(RoutingTable(definitions).route(Target(content.url)))
        return ScenarioMatching.bestMatch(
            of: service, variables: candidate.variables, request: content, ruleSets: RuleSets(definitions)
        ) == scenario
    }

    @Test func theValueOfAVariableIsEvaluated() throws {
        let realURL = "https://api.example.com/customer/{id}"

        #expect(try matches("123", .to("https://api.example.com/customer/123"), realURL: realURL))
        #expect(try matches("123", .to("https://api.example.com/customer/456"), realURL: realURL) == false)
    }

    @Test func theQueryStringIsEvaluatedAfterDecoding() throws {
        #expect(try matches("name=jane doe", .to("\(quotes)?name=jane%20doe")))
    }

    @Test func aPlusSignStandsForASpace() throws {
        #expect(try matches("jane doe", .to("\(quotes)?name=jane+doe")))
    }

    @Test func theBodyIsEvaluated() throws {
        let order = "<order><tier>gold</tier></order>"

        #expect(try matches("<tier>gold</tier>", .to(quotes, method: "POST", body: order)))
        #expect(try matches("<tier>gold</tier>", .to(quotes, method: "POST", body: "<order/>")) == false)
    }

    @Test func thePartsFollowEachOtherDirectly() throws {
        let realURL = "https://api.example.com/customer/{id}"

        #expect(try matches("7page", .to("https://api.example.com/customer/7?page=2"), realURL: realURL))
    }

    @Test func anEmptyParameterIsLeftOut() throws {
        #expect(try matches("a=1&b=2", .to("\(quotes)?a=1&&b=2")))
        #expect(try evaluationText(query: "a=1&&b=2") == "a=1&b=2")
        #expect(try evaluationText(query: "&a=1&") == "a=1")
        #expect(try evaluationText(query: "&&").isEmpty)
        #expect(try evaluationText(query: "").isEmpty)
    }

    @Test func literalTextOfTheURLIsNotEvaluated() throws {
        let list = "https://api.example.com/orders/list"
        let items = "https://api.example.com/orders/{id}/items"

        #expect(try matches("orders", .to(list), realURL: list) == false)
        #expect(try matches("items", .to("https://api.example.com/orders/7/items"), realURL: items) == false)
        #expect(try matches("example", .to(list), realURL: list) == false)
    }

    @Test func theHeadersAreNotEvaluated() throws {
        let headers = [Header(name: "X-Tier", value: "gold"), Header(name: "Cookie", value: "tier=gold")]
        let content = try RequestContent(.to(quotes, headers: headers))

        #expect(try matches("gold", .to(quotes, headers: headers)) == false)
        #expect(ScenarioMatching.evaluationText(variables: [], request: content).isEmpty)
    }

    @Test func theEvaluationTextHoldsTheVariablesTheParametersAndTheBodyWithNothingBetweenThem() throws {
        let variables: KeyValuePairs = ["hotel": "12", "booking": "34"]

        #expect(try evaluationText(query: "p=1&q=2", body: "body", variables: variables) == "1234p=1&q=2body")
        #expect(try evaluationText(variables: variables) == "1234")
        #expect(try evaluationText(query: "p=1&q=2") == "p=1&q=2")
        #expect(try evaluationText(body: "body") == "body")
        #expect(try evaluationText().isEmpty)
    }

    @Test func theValuesOfSeveralVariablesAreEvaluatedInTheOrderOfThePattern() throws {
        let realURL = "https://api.example.com/hotels/{hotel}/bookings/{booking}"
        let request = try MockRequest.to("https://api.example.com/hotels/12/bookings/42")

        #expect(try matches("1242", request, realURL: realURL))
        #expect(try matches("4212", request, realURL: realURL) == false)
    }

    @Test func theParametersAreInTheOrderOfTheRequestAndWrittenAsTheRequestHasThem() throws {
        #expect(try evaluationText(query: "b=2&a=1") == "b=2&a=1")
        #expect(try evaluationText(query: "a=1&b=2&a=3") == "a=1&b=2&a=3")
        #expect(try evaluationText(query: "debug=") == "debug=")
        #expect(try evaluationText(query: "wsdl") == "wsdl")
        #expect(try evaluationText(query: "=5&a=b=c") == "=5&a=b=c")
    }

    @Test func theTextIsDecodedAsFormDataIs() throws {
        #expect(try evaluationText(query: "name=jane%20doe") == "name=jane doe")
        #expect(try evaluationText(body: "first+last") == "first last")
        #expect(try evaluationText(query: "phone=%2B15551234") == "phone=+15551234")
        #expect(try evaluationText(body: "caf%C3%A9+%E2%82%AC") == "café €")
        #expect(try evaluationText(query: "q=%2541") == "q=%41")
    }

    @Test func aPercentSignThatStartsNoEscapeStaysAsItIs() throws {
        #expect(try evaluationText(body: "discount=100% off") == "discount=100% off")
        #expect(try evaluationText(query: "q=%zz&r=%4") == "q=%zz&r=%4")
        #expect(try evaluationText(body: "100%") == "100%")
    }

    @Test func theValuesOfTheVariablesAreDecodedWithTheRestOfTheText() throws {
        #expect(try evaluationText(variables: ["id": "a+b"]) == "a b")
        #expect(try evaluationText(variables: ["id": "%41"]) == "A")
    }

    @Test func aBodyOfNothingButWhitespaceIsLeftOut() throws {
        #expect(try evaluationText(query: "q=1", body: " \r\n\t") == "q=1")
        #expect(try evaluationText(query: "q=1", body: " x ") == "q=1 x ")
    }

    @Test func theFieldsOfAFormAreEvaluatedAsPartOfTheBody() throws {
        let form = try MockRequest.to(
            "\(quotes)?a=1", method: "POST", headers: [RequestContent.formHeader], body: "ticker=goog&name=jane+doe"
        )

        let text = ScenarioMatching.evaluationText(variables: [], request: RequestContent(form))

        #expect(text == "a=1ticker=goog&name=jane doe")
    }

    @Test func theBodyIsReadInTheCharsetThatTheRequestDeclares() throws {
        let latin1 = Header(name: "Content-Type", value: "text/plain; charset=ISO-8859-1")
        let coffee = Data([0x63, 0x61, 0x66, 0xE9])
        let request = try MockRequest(url: .of(quotes), method: "POST", headers: [latin1], body: coffee)

        #expect(ScenarioMatching.evaluationText(variables: [], request: RequestContent(request)) == "café")
    }
}
