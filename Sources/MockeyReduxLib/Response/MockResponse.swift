import Foundation

/// A response to a request, as a value: the status code, the headers, and the body.
///
/// An engine gives such a response for a request that it answers, see ``HandledRequest``.
public struct MockResponse: Hashable, Sendable {
    /// The HTTP status code.
    public let statusCode: Int

    /// The headers of the response, in the order in which they are sent. A name can occur more than once.
    public let headers: [Header]

    /// The body of the response, which is empty for a response without one.
    public let body: Data

    /// Creates a response.
    ///
    /// - Parameters:
    ///   - statusCode: The HTTP status code.
    ///   - headers: The headers of the response, in the order in which they are sent.
    ///   - body: The body of the response.
    public init(statusCode: Int, headers: [Header] = [], body: Data = Data()) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }
}
