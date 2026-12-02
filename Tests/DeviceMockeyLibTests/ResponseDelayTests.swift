import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of "Response delay" of the specification `scenario-responses`, and the scenarios "No delay"
/// and "Cancellation during a delay" of `request-handling`. The cases follow `ResponseDelayTest` of Mockey
/// Redux, which tells its time by a clock of its own.
///
/// These tests measure time. A response that waits is given no sooner than its delay on any machine, so the
/// delays are the ones of the scenarios. A delay of 5,000 ms is one that no test waits for.
struct ResponseDelayTests {
    /// A request for the service `Customers`.
    private static let customer = "https://api.example.com/customers/7"

    /// A request for the service `Orders` that no scenario of it matches.
    private static let unmatchedOrder = "https://api.example.com/orders?q=other"

    private let clock = ContinuousClock()

    /// Returns an engine for a store that holds the given services.
    private func engine(for services: [Service]) throws -> MockeyEngine {
        try MockeyEngine(store: DefinitionStore(storage: InMemoryDefinitionStorage(Definitions(services: services))))
    }

    /// Returns the service `Customers` in the given mode, with the given delay and a scenario with its own.
    private func customers(delay: Int, scenarioDelay: Int, mode: ResponseMode = .static) throws -> Service {
        try Mock.service(
            "Customers",
            realURLs: ["https://api.example.com/customers/{id}"],
            mode: mode,
            delay: delay,
            scenarios: [Mock.scenario("gold", body: "gold", delay: scenarioDelay)]
        )
    }

    /// Returns the dynamic-mode service `Orders` with the given delay, a scenario that matches `known`, and
    /// the given error scenario.
    private func orders(delay: Int, errorScenario: Scenario? = nil) throws -> Service {
        let known = try Mock.scenario("known", criterion: .containing("known"))
        return try Mock.service(
            "Orders",
            realURLs: ["https://api.example.com/orders"],
            mode: .dynamic,
            delay: delay,
            scenarios: [known] + (errorScenario.map { [$0] } ?? []),
            errorScenario: errorScenario?.name
        )
    }

    /// Returns the result of a request for the URL, and the time from handing the request over to the result.
    private func timed(
        _ engine: MockeyEngine,
        _ url: String
    ) async throws -> (result: HandledRequest, elapsed: Duration) {
        let request = try MockRequest.to(url)
        let start = clock.now
        let result = try await engine.handle(request)
        return (result, start.duration(to: clock.now))
    }

    @Test func theDelayOfAScenarioCountsInThePlaceOfAShorterDelayOfItsService() async throws {
        let engine = try engine(for: [customers(delay: 100, scenarioDelay: 500)])

        let (result, elapsed) = try await timed(engine, Self.customer)

        #expect(result.outcome == .scenarioServed)
        #expect(elapsed >= .milliseconds(500))
    }

    @Test func theDelayOfAScenarioCountsInThePlaceOfALongerDelayOfItsService() async throws {
        let engine = try engine(for: [customers(delay: 5_000, scenarioDelay: 100)])

        let (result, elapsed) = try await timed(engine, Self.customer)

        #expect(result.outcome == .scenarioServed)
        #expect(elapsed >= .milliseconds(100))
        #expect(elapsed < .milliseconds(5_000))
    }

    @Test func theDelayOfTheServiceCountsForAScenarioWithoutOne() async throws {
        let engine = try engine(for: [customers(delay: 100, scenarioDelay: 0)])

        let (result, elapsed) = try await timed(engine, Self.customer)

        #expect(result.outcome == .scenarioServed)
        #expect(elapsed >= .milliseconds(100))
    }

    @Test func anErrorScenarioWaitsAsAnyScenarioDoes() async throws {
        let error = try Mock.scenario("error", status: 500, delay: 300)
        let engine = try engine(for: [orders(delay: 100, errorScenario: error)])

        let (result, elapsed) = try await timed(engine, Self.unmatchedOrder)

        #expect(result.outcome == .errorScenarioServed)
        #expect(elapsed >= .milliseconds(300))
    }

    @Test func theBuiltInResponseWaitsForTheDelayOfTheService() async throws {
        let engine = try engine(for: [orders(delay: 100)])

        let (result, elapsed) = try await timed(engine, Self.unmatchedOrder)

        #expect(result.outcome == .noScenarioMatched)
        #expect(result.response?.statusCode == 404)
        #expect(elapsed >= .milliseconds(100))
    }

    @Test func aRequestThatWaitsHoldsUpNoOtherRequest() async throws {
        let engine = try engine(for: [customers(delay: 5_000, scenarioDelay: 0), orders(delay: 0)])
        let slow = try MockRequest.to(Self.customer)
        let fast = try MockRequest.to("https://api.example.com/orders?q=known")
        let start = clock.now
        let waiting = Task {
            try await engine.handle(slow)
        }
        try await Task.sleep(for: .milliseconds(100))

        let result = try await engine.handle(fast)

        #expect(result.outcome == .scenarioServed)
        #expect(start.duration(to: clock.now) < .milliseconds(5_000))
        waiting.cancel()
        await #expect(throws: CancellationError.self) {
            try await waiting.value
        }
    }

    @Test func requestsWaitAtTheSameTimeAndNotOneAfterTheOther() async throws {
        let engine = try engine(for: [customers(delay: 200, scenarioDelay: 0)])
        let request = try MockRequest.to(Self.customer)
        let start = clock.now

        let outcomes = try await withThrowingTaskGroup(of: HandledRequest.Outcome.self) { group in
            for _ in 0..<50 {
                group.addTask {
                    try await engine.handle(request).outcome
                }
            }
            return try await group.reduce(into: [HandledRequest.Outcome]()) { $0.append($1) }
        }

        let elapsed = start.duration(to: clock.now)
        #expect(outcomes == Array(repeating: .scenarioServed, count: 50))
        #expect(elapsed >= .milliseconds(200))
        #expect(elapsed < .milliseconds(50 * 200))
    }

    @Test func aRequestThatIsNotAnsweredWaitsForNoDelay() async throws {
        let engine = try engine(for: [customers(delay: 5_000, scenarioDelay: 5_000, mode: .proxy)])

        let (result, elapsed) = try await timed(engine, Self.customer)

        #expect(result.outcome == .serviceForwards)
        #expect(elapsed < .milliseconds(5_000))
    }

    @Test func aCanceledRequestEndsWithACancellationErrorWithoutWaitingForTheRestOfTheDelay() async throws {
        let engine = try engine(for: [customers(delay: 5_000, scenarioDelay: 0)])
        let request = try MockRequest.to(Self.customer)
        let start = clock.now
        let handling = Task {
            try await engine.handle(request)
        }
        try await Task.sleep(for: .milliseconds(100))

        handling.cancel()

        await #expect(throws: CancellationError.self) {
            try await handling.value
        }
        #expect(start.duration(to: clock.now) < .milliseconds(5_000))
    }

    @Test func handlingARequestThrowsNothingButACancellationError() async throws {
        let engine = try engine(for: [customers(delay: 0, scenarioDelay: 0)])
        let request = try MockRequest.to(Self.customer)

        do {
            let result = try await engine.handle(request)
            #expect(result.outcome == .scenarioServed)
        } catch {
            let cancellation: CancellationError = error
            Issue.record("A request that waits for nothing was canceled: \(cancellation)")
        }
    }

    @Test func aRequestOfATaskThatIsCanceledAlreadyDoesNotWaitAtAll() async throws {
        let engine = try engine(for: [customers(delay: 5_000, scenarioDelay: 0)])
        let request = try MockRequest.to(Self.customer)
        let start = clock.now
        let handling = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await engine.handle(request)
        }

        await #expect(throws: CancellationError.self) {
            try await handling.value
        }
        #expect(start.duration(to: clock.now) < .milliseconds(5_000))
    }
}
