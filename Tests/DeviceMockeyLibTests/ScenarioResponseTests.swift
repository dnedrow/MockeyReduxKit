@testable import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Status and headers of the selected scenario", "Body fidelity", and "Body encoding" of the
/// specification `scenario-responses`, with the cases of `ScenarioResponseTest` of Mockey Redux.
struct ScenarioResponseTests {
    /// Returns the body of the response of a scenario with the given body and headers.
    private func body(of text: String, _ headers: Header...) throws -> [UInt8] {
        try [UInt8](Mock.scenario("encoded", body: text, headers: headers).response().body)
    }

    private func contentType(_ value: String) -> Header {
        Header(name: "Content-Type", value: value)
    }

    @Test func theResponseHasTheStatusAndTheHeadersOfTheScenario() throws {
        let headers = [Header(name: "Location", value: "/orders/9"), Header(name: "X-Trace", value: "a")]

        let response = try Mock.scenario("created", status: 201, headers: headers).response()

        #expect(response.statusCode == 201)
        #expect(response.headers == headers)
    }

    @Test func headersThatShareANameAreAllKeptInTheirOrder() throws {
        let headers = [
            Header(name: "Set-Cookie", value: "a=1"),
            Header(name: "Content-Type", value: "application/json"),
            Header(name: "Set-Cookie", value: "b=2")
        ]

        #expect(try Mock.scenario("cookies", headers: headers).response().headers == headers)
    }

    @Test func noHeaderIsAdded() throws {
        #expect(try Mock.scenario("plain", body: "text").response().headers.isEmpty)
        #expect(try Mock.scenario("empty").response() == MockResponse(statusCode: 200))
    }

    @Test func theBodyIsGivenExactlyAsStored() throws {
        let response = try Mock.scenario("ok", body: #"{"ok":true}"#).response()

        #expect(response.body == Data(#"{"ok":true}"#.utf8))
        #expect(response.body.count == 11)
    }

    @Test func anEmptyBodyStaysEmpty() throws {
        #expect(try body(of: "").isEmpty)
        #expect(try body(of: "", contentType("text/plain; charset=UTF-16")).isEmpty)
        #expect(try body(of: "", contentType("text/plain; charset=ISO-8859-1")).isEmpty)
    }

    @Test func whitespaceAroundAndInsideTheBodyIsKept() throws {
        let text = "  line one\r\n\tline two\n\n"

        #expect(try body(of: text) == [UInt8](text.utf8))
    }

    @Test func theBodyIsEncodedAsUTF8ByDefault() throws {
        #expect(try body(of: "é") == [0xC3, 0xA9])
    }

    @Test func aContentTypeWithoutACharsetLeavesUTF8() throws {
        #expect(try body(of: "é", contentType("application/json")) == [0xC3, 0xA9])
        #expect(try body(of: "é", contentType("text/plain; format=flowed")) == [0xC3, 0xA9])
    }

    @Test func theDeclaredCharsetIsHonored() throws {
        #expect(try body(of: "é", contentType("text/plain; charset=ISO-8859-1")) == [0xE9])
        #expect(try body(of: "€", contentType("text/plain; charset=windows-1252")) == [0x80])
        #expect(try body(of: "é", contentType("text/plain; charset=UTF-16")) == [0xFE, 0xFF, 0x00, 0xE9])
        #expect(try body(of: "é", contentType("text/plain; charset=UTF-8")) == [0xC3, 0xA9])
    }

    @Test func theCharsetIsFoundInAnyLetterCaseAndInQuotes() throws {
        let header = Header(name: "content-type", value: #"Text/Plain; Format=flowed; CHARSET="iso-8859-1""#)

        #expect(try body(of: "é", header) == [0xE9])
    }

    @Test func aCharacterThatTheCharsetCannotEncodeIsSentAsAQuestionMark() throws {
        let latin1 = contentType("text/plain; charset=ISO-8859-1")
        let encoded = [UInt8](#"{"text":""#.utf8) + [0xE9, 0x3F, 0x3F, 0x3F] + [UInt8](#""}"#.utf8)

        #expect(try body(of: "€", latin1) == [0x3F])
        #expect(try body(of: #"{"text":"é€日😀"}"#, latin1) == encoded)
        #expect(try body(of: "é", contentType("text/plain; charset=US-ASCII")) == [0x3F])
    }

    @Test func onlyTheContentTypeDeclaresTheCharset() throws {
        let mentionsLatin1 = Header(name: "X-Charset", value: "text/plain; charset=ISO-8859-1")
        let accepts = Header(name: "Accept-Charset", value: "ISO-8859-1")

        #expect(try body(of: "é", Header(name: "X-Note", value: "prefers UTF-8 output")) == [0xC3, 0xA9])
        #expect(try body(of: "é", mentionsLatin1, accepts) == [0xC3, 0xA9])
    }

    @Test func ofSeveralContentTypesTheFirstCounts() throws {
        let latin1 = contentType("text/plain; charset=ISO-8859-1")
        let utf8 = contentType("text/plain; charset=UTF-8")

        #expect(try body(of: "é", latin1, utf8) == [0xE9])
        #expect(try body(of: "é", utf8, latin1) == [0xC3, 0xA9])
    }

    @Test(arguments: ["text/plain; charset=no-such-charset", "text/plain; charset=", "text/plain; charset=not a name"])
    func aCharsetThatIsNotKnownLeavesUTF8(value: String) throws {
        #expect(try body(of: "é", contentType(value)) == [0xC3, 0xA9])
    }

    @Test func aBuiltInResponseIsPlainTextInUTF8() {
        let response = MockResponse.builtIn(statusCode: 404, explanation: "No scenario of the service 'Café' matches.")

        #expect(response.statusCode == 404)
        #expect(response.headers == [Header(name: "Content-Type", value: "text/plain; charset=utf-8")])
        #expect(response.body == Data("No scenario of the service 'Café' matches.".utf8))
    }
}
