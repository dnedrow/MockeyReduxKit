import Foundation

/// A request of an app, as a value: the URL, the method, the headers, and the body.
///
/// An engine takes such a request and says what becomes of it, see ``MockeyEngine/handle(_:)``. The URL is
/// the one that the app addresses, with its query string. Nothing sends the request anywhere.
public struct MockRequest: Hashable, Sendable {
    /// The URL that the request is for, with its query string.
    public let url: URL

    /// The HTTP method, such as `GET` or `POST`.
    public let method: String

    /// The headers of the request, in the order in which they are sent. A name can occur more than once.
    public let headers: [Header]

    /// The body of the request, which is empty for a request without one.
    public let body: Data

    /// Creates a request.
    ///
    /// - Parameters:
    ///   - url: The URL that the request is for, with its query string.
    ///   - method: The HTTP method. A request that is created without one is a `GET` request.
    ///   - headers: The headers of the request, in the order in which they are sent.
    ///   - body: The body of the request.
    public init(url: URL, method: String = "GET", headers: [Header] = [], body: Data = Data()) {
        self.url = url
        self.method = method
        self.headers = headers
        self.body = body
    }
}
