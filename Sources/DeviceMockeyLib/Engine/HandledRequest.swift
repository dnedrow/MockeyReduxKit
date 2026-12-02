/// A request that an engine has handled: what became of it, and the response for it or the URL that it is to
/// be forwarded to.
///
/// An engine answers a request with a scenario, or with a response of its own when no scenario matches. It
/// does not answer a request for a service that forwards its requests, or a request that no service matches:
/// such a request is meant for a real service, and the engine sends it nowhere.
public struct HandledRequest: Hashable, Sendable {
    /// What became of a handled request. Every handled request has exactly one outcome.
    public enum Outcome: Hashable, Sendable {
        /// A scenario answered as the mode of its service has it: the default scenario in static mode, or the
        /// scenario that matched the request best in dynamic mode.
        case scenarioServed

        /// No scenario matched the request, and the error scenario of the service or the universal error
        /// scenario answered.
        case errorScenarioServed

        /// No scenario matched the request, and no error scenario is designated. The engine answered with the
        /// status 404.
        case noScenarioMatched

        /// The service forwards its requests: it is in proxy mode, or it has no scenario. The engine did not
        /// answer.
        case serviceForwards

        /// No service matches the target of the request. The engine did not answer.
        case noServiceMatched
    }

    /// What a handled request gets: a response of the engine, or the URL that the request is to be forwarded
    /// to.
    public enum Answer: Hashable, Sendable {
        /// The engine answers the request with this response.
        case response(MockResponse)

        /// The engine does not answer the request. The request is meant for the real service at this URL,
        /// which is the target after twisting, followed by the query string of the request. The URL is a text,
        /// because a twist configuration can make any text of a target.
        case forward(to: String)
    }

    /// What became of the request.
    public let outcome: Outcome

    /// The response for the request, or the URL that the request is to be forwarded to.
    public let answer: Answer

    /// The target that the request was handled as: its URL without the query string, as the enabled twist
    /// configuration rewrote it.
    public let target: String

    /// The service that the request was routed to, or `nil` when no service matches.
    public let service: Service?

    /// The mode in which the service was handled, or `nil` when no service matches. A service without
    /// scenarios is handled in proxy mode, whatever its response mode is.
    public let responseMode: ResponseMode?

    /// The scenario that gave the response, or `nil` when no scenario answered.
    public let scenario: Scenario?

    /// Why the engine answered itself, or why it did not answer. A request that a scenario answered has no
    /// explanation.
    public let explanation: String?

    /// The response for the request, or `nil` when the engine did not answer.
    public var response: MockResponse? {
        if case .response(let response) = answer {
            response
        } else {
            nil
        }
    }

    /// The URL that the request is to be forwarded to, or `nil` when the engine answered.
    public var forwardURL: String? {
        if case .forward(let url) = answer {
            url
        } else {
            nil
        }
    }
}
