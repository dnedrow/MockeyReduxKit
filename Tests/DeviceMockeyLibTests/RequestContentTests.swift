@testable import DeviceMockeyLib
import Foundation
import Testing

/// How a request is read: the scenarios of "The URL of a request is its target" of the specification
/// `request-routing`, and the parameters and the body text that the scenarios of "Parameters of a request" and
/// "Request body as text" of the specification `rule-sets` rely on.
struct RequestContentTests {
    private let form = Header(name: "Content-Type", value: "application/x-www-form-urlencoded")

    private func address(_ url: String) throws -> RequestAddress {
        try RequestAddress(.of(url))
    }

    private func content(
        _ url: String = "https://api.example.com/quotes",
        headers: [Header] = [],
        body: Data = Data()
    ) throws -> RequestContent {
        try RequestContent(MockRequest(url: .of(url), headers: headers, body: body))
    }

    @Test func aURLWithAQueryStringIsItsTargetAndItsQueryString() throws {
        let address = try address("https://api.example.com/users?page=2")

        #expect(address.text == "https://api.example.com/users")
        #expect(address.query == "page=2")
    }

    @Test func aURLWithoutAQueryStringIsItsTarget() throws {
        let address = try address("https://api.example.com/users")

        #expect(address.text == "https://api.example.com/users")
        #expect(address.query == nil)
    }

    @Test func aFragmentIsNoPartOfTheTargetAndOfTheQueryString() throws {
        let address = try address("https://api.example.com/users?page=2#top")
        let questionMarkInFragment = try self.address("https://api.example.com/users#top?page=2")

        #expect(address.text == "https://api.example.com/users")
        #expect(address.query == "page=2")
        #expect(try questionMarkInFragment == self.address("https://api.example.com/users"))
    }

    @Test func theQueryStringIsWhatFollowsTheFirstQuestionMark() throws {
        #expect(try address("https://api.example.com/search?q=a?b").query == "q=a?b")
        #expect(try address("https://api.example.com/users?").query == "")
    }

    @Test func theURLIsReadAsItIsWritten() throws {
        let address = try address("HTTPS://API.Example.com:443/hello%20world/?name=jane%20doe")

        #expect(address.text == "HTTPS://API.Example.com:443/hello%20world/")
        #expect(address.query == "name=jane%20doe")
    }

    @Test func aRequestIsReadWithItsMethodItsURLAndItsHeaders() throws {
        let headers = [Header(name: "Accept", value: "text/html"), Header(name: "Accept", value: "*/*")]
        let users = try URL.of("https://api.example.com/users?page=2#top")
        let request = MockRequest(url: users, method: "DELETE", headers: headers)

        let content = RequestContent(request)

        #expect(content.method == "DELETE")
        #expect(content.url == "https://api.example.com/users")
        #expect(content.query == "page=2")
        #expect(content.headers == headers)
    }

    @Test func namesAndValuesOfParametersAreDecoded() throws {
        let content = try content("https://api.example.com/quotes?full+name=jane%20doe")

        #expect(content.parameters == [Parameter(name: "full name", value: "jane doe")])
    }

    @Test func theParametersOfTheQueryStringAreInTheOrderOfTheRequest() throws {
        let content = try content("https://api.example.com/quotes?ticker=MSFT&page=2&ticker=GOOG")

        #expect(content.parameters.map(\.name) == ["ticker", "page", "ticker"])
        #expect(content.parameters.map(\.value) == ["MSFT", "2", "GOOG"])
    }

    @Test func theFieldsOfAURLEncodedFormFollowTheParametersOfTheQueryString() throws {
        let content = try content("https://api.example.com/quotes?a=1", headers: [form], body: Data("b=888".utf8))

        #expect(content.parameters == [Parameter(name: "a", value: "1"), Parameter(name: "b", value: "888")])
    }

    @Test func aFormIsKnownByItsMediaTypeInAnyLetterCaseAndWithParameters() throws {
        let header = Header(name: "content-type", value: "Application/X-WWW-Form-Urlencoded; charset=UTF-8")

        let content = try content(headers: [header], body: Data("ticker=GOOG".utf8))

        #expect(content.parameters == [Parameter(name: "ticker", value: "GOOG")])
    }

    @Test func aBodyThatIsNoFormHasNoFields() throws {
        let plain = Header(name: "Content-Type", value: "text/plain")

        #expect(try content(headers: [plain], body: Data("ticker=GOOG".utf8)).parameters.isEmpty)
        #expect(try content(body: Data("ticker=GOOG".utf8)).parameters.isEmpty)
    }

    @Test func aParameterWithoutAnEqualsSignHasAnEmptyValue() throws {
        let content = try content("https://api.example.com/quotes?debug&page=2")

        #expect(content.parameters == [Parameter(name: "debug", value: ""), Parameter(name: "page", value: "2")])
    }

    @Test func onlyTheFirstEqualsSignSeparatesANameFromItsValue() throws {
        #expect(try content("https://api.example.com/quotes?a=b=c").parameters == [Parameter(name: "a", value: "b=c")])
    }

    @Test func nothingBetweenTwoSeparatorsIsNoParameter() throws {
        let content = try content("https://api.example.com/quotes?a=1&&b=2&")

        #expect(content.parameters == [Parameter(name: "a", value: "1"), Parameter(name: "b", value: "2")])
        #expect(try self.content("https://api.example.com/quotes?").parameters.isEmpty)
    }

    @Test func theBodyIsReadInTheCharsetThatTheRequestDeclares() throws {
        let latin1 = Header(name: "Content-Type", value: "text/plain; charset=ISO-8859-1")

        #expect(try content(headers: [latin1], body: Data([0xE9])).bodyText == "é")
    }

    @Test func theBodyIsReadAsUTF8WhenTheRequestDeclaresNoCharsetOrOneThatIsNotKnown() throws {
        let plain = Header(name: "Content-Type", value: "text/plain")
        let unknown = Header(name: "Content-Type", value: "text/plain; charset=no-such-charset")
        let body = Data([0xC3, 0xA9])

        #expect(try content(body: body).bodyText == "é")
        #expect(try content(headers: [plain], body: body).bodyText == "é")
        #expect(try content(headers: [unknown], body: body).bodyText == "é")
    }

    @Test func bytesThatAreNoTextBecomeTheReplacementCharacter() throws {
        #expect(try content(body: Data([0x61, 0xFF, 0x62])).bodyText == "a\u{FFFD}b")
    }

    @Test func theContentTypeIsTheFirstHeaderOfThatNameInAnyLetterCase() throws {
        let headers = [
            Header(name: "Accept", value: "text/plain; charset=UTF-8"),
            Header(name: "CONTENT-TYPE", value: "text/plain; charset=ISO-8859-1"),
            Header(name: "Content-Type", value: "text/plain; charset=UTF-8")
        ]

        #expect(try content(headers: headers, body: Data([0xE9])).bodyText == "é")
    }

    @Test func aBodyOfNothingButWhitespaceIsNoTextToEvaluate() throws {
        #expect(try content(body: Data("  \n".utf8)).bodyText == nil)
        #expect(try content(body: Data("\t\r\n ".utf8)).bodyText == nil)
        #expect(try content().bodyText == nil)
        #expect(try content(body: Data(" a ".utf8)).bodyText == " a ")
    }
}
