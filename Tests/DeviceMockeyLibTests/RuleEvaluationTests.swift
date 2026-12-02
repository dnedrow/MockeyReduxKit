@testable import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "What each group evaluates", "Parameters of a request", "Request body as text", and "Keyed
/// rules" of the specification `rule-sets`, with the cases of `RuleEvaluationTest` of Mockey Redux.
struct RuleEvaluationTests {
    private func isSatisfied(
        _ groups: KeyValuePairs<String, [Rules.Members]>,
        by request: RequestContent
    ) throws -> Bool {
        try Rules.ruleSet(groups).evaluate(request).isSatisfied
    }

    @Test func aURLRuleSeesTheURLOfTheRequest() throws {
        let rules: KeyValuePairs = ["url": [Rules.required(#"\b123\b"#)]]

        #expect(try isSatisfied(rules, by: .of("https://api.example.com/customer/123?page=2")))
        #expect(try isSatisfied(rules, by: .of("https://api.example.com/customer/1234")) == false)
    }

    @Test func aURLRuleDoesNotSeeTheQueryString() throws {
        let request = try RequestContent.of("https://api.example.com/customer/123?page=2")

        #expect(try isSatisfied(["url": [Rules.string("page=2")]], by: request) == false)
        #expect(try isSatisfied(["url": [Rules.required("page")]], by: request) == false)
    }

    @Test func aURLRuleDoesNotSeeAFragment() throws {
        let request = try RequestContent.of("https://api.example.com/customer/123#top")

        #expect(try isSatisfied(["url": [Rules.string("top")]], by: request) == false)
        #expect(try isSatisfied(["url": [Rules.required("123$")]], by: request))
    }

    @Test func aURLRuleSeesTheURLAsItIsWritten() throws {
        let request = try RequestContent.of("https://api.example.com/hello%20world/%7Bemea%7D")

        #expect(try isSatisfied(["url": [Rules.string("hello%20world")]], by: request))
        #expect(try isSatisfied(["url": [Rules.required("world/.*emea")]], by: request))
        #expect(try isSatisfied(["url": [Rules.string("%7BEMEA%7D")]], by: request))
        #expect(try isSatisfied(["url": [Rules.string("{emea}")]], by: request) == false)
        #expect(try isSatisfied(["url": [Rules.string("hello world")]], by: request) == false)
    }

    @Test func aHeaderRuleSeesEveryHeader() throws {
        let sent = [
            Header(name: "Host", value: "api.example.com"),
            Header(name: "Cookie", value: "session=abc"),
            Header(name: "Content-Length", value: "7"),
            Header(name: "Accept-Encoding", value: "gzip"),
            Header(name: "If-None-Match", value: #""v1""#),
            Header(name: "If-Modified-Since", value: "Mon, 23 Nov 2026 00:00:00 GMT")
        ]
        let request = try RequestContent.of(headers: sent)

        #expect(try isSatisfied(["headers": [Rules.string("session=", key: "Cookie")]], by: request))
        for header in sent {
            #expect(try isSatisfied(["headers": [Rules.string(header.value, key: header.name)]], by: request))
        }
    }

    @Test func aParameterRuleSeesFormFields() throws {
        let keyed: KeyValuePairs = ["parameters": [Rules.string("goog", key: "ticker")]]
        let any: KeyValuePairs = ["parameters": [Rules.string("goog", key: "*")]]

        #expect(try isSatisfied(keyed, by: .form("ticker=GOOG")))
        #expect(try isSatisfied(any, by: .form("ticker=GOOG")))
        #expect(try isSatisfied(keyed, by: .form("ticker=FB")) == false)
    }

    @Test func namesAndValuesOfParametersAreDecoded() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.string("jane doe", key: "full name")]]

        #expect(try isSatisfied(rules, by: .of("https://api.example.com/people?full+name=jane%20doe")))
    }

    @Test func aParameterRuleSeesTheQueryStringAndTheFormTogether() throws {
        let any: KeyValuePairs = ["parameters": [Rules.string("888", key: "*")]]
        let both: KeyValuePairs = [
            "parameters": [Rules.string("goog", key: "ticker"), Rules.string("nasdaq", key: "exchange")]
        ]

        #expect(try isSatisfied(any, by: .form("b=888", url: "https://api.example.com/quote?a=1")))
        #expect(try isSatisfied(both, by: .form("exchange=nasdaq", url: "https://api.example.com/quote?ticker=goog")))
    }

    @Test func aBodyThatIsNoFormHasNoParameters() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.string("goog", key: "ticker")]]
        let plain = Header(name: "Content-Type", value: "text/plain")

        #expect(try isSatisfied(rules, by: .of(method: "POST", headers: [plain], body: "ticker=GOOG")) == false)
    }

    @Test func aParameterWithoutAnEqualsSignHasAnEmptyValue() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.string("", key: "debug")]]

        #expect(try isSatisfied(rules, by: .of("https://api.example.com/quote?debug&page=2")))
        #expect(try isSatisfied(rules, by: .of("https://api.example.com/quote?page=2")) == false)
    }

    @Test func aBodyRuleSeesTheBodyInTheCharsetThatTheRequestDeclares() throws {
        let rules = try Rules.ruleSet(["body": [Rules.string("é")]])
        let latin1 = Header(name: "Content-Type", value: "text/plain; charset=ISO-8859-1")
        let url = try URL.of("https://api.example.com/menu")

        let declared = MockRequest(url: url, method: "POST", headers: [latin1], body: Data([0xE9]))
        let utf8 = MockRequest(url: url, method: "POST", body: Data([0xC3, 0xA9]))
        let undeclared = MockRequest(url: url, method: "POST", body: Data([0xE9]))

        #expect(rules.evaluate(RequestContent(declared)).isSatisfied)
        #expect(rules.evaluate(RequestContent(utf8)).isSatisfied)
        #expect(rules.evaluate(RequestContent(undeclared)).isSatisfied == false)
    }

    @Test func aBodyOfNothingButWhitespaceIsNoValue() throws {
        let blank = try RequestContent.of(method: "POST", body: "  \n")

        #expect(try isSatisfied(["body": [Rules.string("")]], by: blank) == false)
        #expect(try isSatisfied(["body": [Rules.required(#"\s"#)]], by: blank) == false)
        #expect(try isSatisfied(["body": [Rules.optional(#"\d+"#)]], by: blank))
        #expect(try isSatisfied(["body": [Rules.string("")]], by: .of(method: "POST", body: " x ")))
    }

    @Test func theKeyOfARuleIsComparedWithoutRegardToLetterCase() throws {
        let header: KeyValuePairs = ["headers": [Rules.string("PUT", key: "x-http-method-override")]]
        let parameter: KeyValuePairs = ["parameters": [Rules.string("goog", key: "TICKER")]]

        #expect(try isSatisfied(header, by: .of(headers: [Header(name: "X-HTTP-Method-Override", value: "PUT")])))
        #expect(try isSatisfied(parameter, by: .of("https://api.example.com/quote?ticker=goog")))
    }

    @Test func theKeyStarEvaluatesTheValuesOfAllParameters() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.string("888", key: "*")]]

        #expect(try isSatisfied(rules, by: .of("https://api.example.com/quote?a=1&b=888")))
        #expect(try isSatisfied(rules, by: .of("https://api.example.com/quote?a=1&b=2")) == false)
        #expect(try isSatisfied(rules, by: .of()) == false)
    }

    @Test func theKeyStarEvaluatesTheValuesOfAllHeaders() throws {
        let rules: KeyValuePairs = ["headers": [Rules.string("gold", key: "*")]]
        let accept = Header(name: "Accept", value: "*/*")

        #expect(try isSatisfied(rules, by: .of(headers: [accept, Header(name: "X-Tier", value: "Gold")])))
        #expect(try isSatisfied(rules, by: .of(headers: [accept, Header(name: "X-Tier", value: "silver")])) == false)
    }

    @Test func onlyTheKeyStarStandsForAllParameters() throws {
        let rules: KeyValuePairs = ["parameters": [Rules.string("goog", key: "tick*")]]

        #expect(try isSatisfied(rules, by: .of("https://api.example.com/quote?ticker=GOOG")) == false)
        #expect(try isSatisfied(rules, by: .of("https://api.example.com/quote?other=GOOG")) == false)
        #expect(try isSatisfied(rules, by: .of("https://api.example.com/quote?tick*=GOOG")))
    }

    @Test func aRuleEvaluatesTheValuesOfAllSpellingsOfItsKeyTogether() throws {
        let rules = try Rules.ruleSet(["parameters": [Rules.string("goog", key: "ticker")]])

        #expect(try rules.evaluate(.of("https://api.example.com/quote?Ticker=fb&ticker=goog")).satisfiedRuleCount == 1)
        #expect(try rules.evaluate(.of("https://api.example.com/quote?Ticker=fb&ticker=goog")).isSatisfied)
        #expect(try rules.evaluate(.of("https://api.example.com/quote?Ticker=fb&ticker=msft")).isSatisfied == false)
    }
}
