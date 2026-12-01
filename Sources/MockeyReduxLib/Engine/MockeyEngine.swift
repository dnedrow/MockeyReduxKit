/// A mock engine. It handles the requests of an app as the definitions of a definition store say: a service
/// answers a request with one of its scenarios.
///
/// An engine opens no network connection and no listener. An app hands it a request as a value and gets the
/// result as a value, see ``handle(_:)``. The engine keeps no definitions of its own: it answers with the
/// current definitions of its store. An import into the store counts for the requests after it, and so do a
/// plan that the store applied and a pick.
///
/// Any number of tasks can use an engine at the same time. A request is handled under the definitions as they
/// are when the engine takes it up, and no request sees an import, a plan, or a pick that is half done.
public actor MockeyEngine {
    private let store: DefinitionStore

    /// What was compiled from the definitions of the store, for the revision that a request last read.
    private var compilations = CompilationCache()

    /// Creates an engine that answers with the definitions of the given store.
    ///
    /// - Parameter store: The store whose current definitions the engine handles requests under.
    public init(store: DefinitionStore) {
        self.store = store
    }

    /// Handles a request, and returns what became of it.
    ///
    /// The request takes these steps:
    ///
    /// 1. The target of the request is its URL, without the query string. The twist configuration that is
    ///    enabled rewrites the target.
    /// 2. The request is routed to the service that the target reaches best, through the mock URL pattern or
    ///    through one of the real URLs of the service.
    /// 3. The service answers in its mode: with its default scenario in static mode, or with the scenario
    ///    that matches the request best in dynamic mode. When no scenario matches, the error scenario of the
    ///    service answers, then the universal error scenario, and then the engine itself with the status 404.
    /// 4. The response waits for the delay of its scenario or of its service. The wait holds up no other
    ///    request.
    ///
    /// The engine does not answer a request for a service that forwards its requests, which is a service in
    /// proxy mode or without scenarios, or a request that no service matches. The result of such a request
    /// names the URL that the request is to be forwarded to, and it is given without a wait. A plan or a pick
    /// can put a service into proxy mode, and the engine then does not answer the requests for that service.
    ///
    /// - Parameter request: The request of the app.
    /// - Returns: The result, which holds the response for the request or the URL to forward the request to.
    /// - Throws: A `CancellationError` when the task is canceled while the response waits for its delay.
    public func handle(_ request: MockRequest) async throws(CancellationError) -> HandledRequest {
        let snapshot = await store.snapshot
        let handling = compilations.compiled(for: snapshot).handling(of: request)
        try await Self.wait(milliseconds: handling.delayMillis)
        return handling.result
    }

    /// Waits for the given time. The wait suspends the task and holds no thread.
    private static func wait(milliseconds: Int) async throws(CancellationError) {
        guard milliseconds > 0 else {
            return
        }
        let (nanoseconds, overflows) = UInt64(milliseconds).multipliedReportingOverflow(by: 1_000_000)
        do {
            try await Task.sleep(nanoseconds: overflows ? .max : nanoseconds)
        } catch {
            throw CancellationError()
        }
    }
}
