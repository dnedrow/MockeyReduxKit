import DeviceMockeyLib
import Foundation
import Testing

/// The request and the response as values.
struct MockRequestTests {
    @Test func aRequestWithOnlyAURLIsAGetRequestWithoutHeadersAndWithoutABody() throws {
        let url = try URL.of("https://api.example.com/users?page=2")

        let request = MockRequest(url: url)

        #expect(request.url == url)
        #expect(request.method == "GET")
        #expect(request.headers.isEmpty)
        #expect(request.body.isEmpty)
    }

    @Test func aRequestHasTheMethodTheHeadersAndTheBodyThatItIsCreatedWith() throws {
        let headers = [Header(name: "Content-Type", value: "application/json")]
        let body = Data(#"{"amount": 25}"#.utf8)
        let orders = try URL.of("https://api.example.com/orders")

        let request = MockRequest(url: orders, method: "POST", headers: headers, body: body)

        #expect(request.method == "POST")
        #expect(request.headers == headers)
        #expect(request.body == body)
    }

    @Test func aRequestKeepsTheOrderOfItsHeadersAndTheNamesThatOccurMoreThanOnce() throws {
        let headers = [
            Header(name: "Accept", value: "text/html"),
            Header(name: "X-Trace", value: "a"),
            Header(name: "Accept", value: "application/json")
        ]

        let request = try MockRequest(url: .of("https://api.example.com/users"), headers: headers)

        #expect(request.headers == headers)
        #expect(request.headers.map(\.name) == ["Accept", "X-Trace", "Accept"])
    }

    @Test func aResponseWithOnlyAStatusCodeHasNoHeadersAndNoBody() {
        let response = MockResponse(statusCode: 204)

        #expect(response.statusCode == 204)
        #expect(response.headers.isEmpty)
        #expect(response.body.isEmpty)
    }

    @Test func aResponseKeepsTheOrderOfItsHeadersAndTheNamesThatOccurMoreThanOnce() {
        let headers = [
            Header(name: "Set-Cookie", value: "a=1"),
            Header(name: "Content-Type", value: "application/json"),
            Header(name: "Set-Cookie", value: "b=2")
        ]

        let response = MockResponse(statusCode: 201, headers: headers, body: Data("{}".utf8))

        #expect(response.headers == headers)
        #expect(response.headers.map(\.name) == ["Set-Cookie", "Content-Type", "Set-Cookie"])
        #expect(response.body == Data("{}".utf8))
    }

    @Test func requestsAndResponsesWithTheSamePartsAreEqual() throws {
        let users = "https://api.example.com/users"

        #expect(try MockRequest.to(users) == MockRequest(url: .of(users)))
        #expect(try MockRequest.to(users) != MockRequest.to(users, method: "POST"))
        #expect(MockResponse(statusCode: 200) == MockResponse(statusCode: 200, headers: [], body: Data()))
        #expect(MockResponse(statusCode: 200) != MockResponse(statusCode: 404))
    }
}
