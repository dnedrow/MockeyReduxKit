#if os(iOS)
import DeviceMockeyLib
import Observation

/// Holds one reading of a definition store, which every screen shows, and makes the changes of the screens.
///
/// The store is the only source of truth, and it sends no notification of a change. The model therefore shows
/// the definitions and the picks as they were when it last read the store. It reads the store when the view
/// tells it to, and after every pick, plan, and reset of its own, whether that succeeded or failed. After a
/// failure, the screens show what the store holds, and not what the person chose.
///
/// The model derives the rows of the lists once for each reading, so no screen derives anything in its
/// `body`.
@MainActor @Observable
final class ScreenModel {
    @ObservationIgnored private let store: DefinitionStore

    /// The definitions and the picks as they were when the model last read the store.
    private(set) var reading: StoreReading

    /// The rows of the lists of the screens, derived from the reading.
    private(set) var rows: Rows

    /// Whether the model has read the store. Before that, a screen has nothing to show, and it does not say
    /// that the store holds nothing.
    private(set) var hasRead: Bool

    /// What the plan did that was applied or picked last on the Plans screen, or `nil` when none was, or when
    /// the definitions no longer hold that plan as it was applied.
    private(set) var planOutcome: PlanOutcome?

    /// The pick, the plan, or the reset that failed last, until the person closed its alert.
    var failure: Failure?

    /// Creates a model for a store. The model has read nothing yet: `refresh()` reads the store.
    init(store: DefinitionStore) {
        self.store = store
        reading = .empty
        rows = .empty
        hasRead = false
    }

    /// Creates a model for a store that shows a reading of that store, for previews and tests.
    init(store: DefinitionStore, reading: StoreReading) {
        self.store = store
        self.reading = reading
        rows = Rows(reading)
        hasRead = true
    }

    /// The definitions as they were when the model last read the store.
    var definitions: Definitions {
        reading.definitions
    }

    /// The picks as they were when the model last read the store.
    var picks: Picks {
        reading.picks
    }

    /// Returns whether the definitions of the reading hold a service with the identifier.
    func holds(_ service: ServiceID) -> Bool {
        rows.detail(of: service) != nil
    }

    /// Reads the definitions and the picks of the store, in one step.
    func refresh() async {
        take(await store.reading())
    }

    /// Picks a response mode for a service, and reads the store.
    ///
    /// - Returns: Whether the pick was made. When it was not, `failure` says why.
    @discardableResult
    func pickResponseMode(_ mode: ResponseMode, for service: ServiceID) async -> Bool {
        await attempt(Texts.couldNotPickResponseMode) { store in
            _ = try await store.pickResponseMode(mode, for: service)
        }
    }

    /// Picks a delay for a service, and reads the store.
    ///
    /// - Returns: Whether the pick was made. When it was not, `failure` says why.
    @discardableResult
    func pickDelay(milliseconds: Int, for service: ServiceID) async -> Bool {
        await attempt(Texts.couldNotPickDelay) { store in
            _ = try await store.pickDelay(milliseconds: milliseconds, for: service)
        }
    }

    /// Picks a scenario of a service as the default scenario of that service, and reads the store.
    ///
    /// - Returns: Whether the pick was made. When it was not, `failure` says why.
    @discardableResult
    func pickDefaultScenario(_ scenario: ScenarioID, for service: ServiceID) async -> Bool {
        await attempt(Texts.couldNotPickDefaultScenario) { store in
            _ = try await store.pickDefaultScenario(scenario, for: service)
        }
    }

    /// Applies a plan, which is not remembered, and reads the store. The outcome of the plan is in
    /// `planOutcome` afterwards. When the plan could not be applied, `failure` says why.
    func applyPlan(_ plan: PlanID) async {
        await attempt(Texts.couldNotApplyPlan) { store in
            let report = try await store.applyPlan(plan)
            self.planOutcome = PlanOutcome(kind: .applied, report: report)
        }
    }

    /// Picks a plan, so that the settings of its items are remembered, and reads the store. The outcome of the
    /// plan is in `planOutcome` afterwards. When the plan could not be picked, `failure` says why.
    func pickPlan(_ plan: PlanID) async {
        await attempt(Texts.couldNotPickPlan) { store in
            let report = try await store.pickPlan(plan)
            self.planOutcome = PlanOutcome(kind: .picked, report: report)
        }
    }

    /// Takes all picks back, and reads the store. When the picks could not be taken back, `failure` says why.
    func resetPicks() async {
        await attempt(Texts.couldNotResetPicks) { store in
            _ = try await store.resetPicks()
        }
    }

    /// Makes a change to the store, and reads the store afterwards, whether the change succeeded or failed.
    ///
    /// A failure is stated together with the reading that follows it, and not before. The view drops the
    /// screens of a service that is gone when the reading changes, and it shows the failure in an alert. A
    /// navigation stack loses a change to its path that arrives while an alert is on its way in, so the two
    /// reach the view in one step.
    ///
    /// - Parameters:
    ///   - title: What is tried, for the failure.
    ///   - change: The change.
    /// - Returns: Whether the change succeeded.
    @discardableResult
    private func attempt(_ title: String, _ change: (DefinitionStore) async throws -> Void) async -> Bool {
        var failed: Failure?
        do {
            try await change(store)
        } catch {
            failed = Failure(title: title, message: error.localizedDescription)
        }
        await refresh()
        if let failed {
            failure = failed
        }
        return failed == nil
    }

    /// Shows a reading of the store. A reading that states what the model shows already changes nothing, so
    /// no screen is drawn again for it.
    private func take(_ new: StoreReading) {
        if hasRead == false {
            hasRead = true
        }
        guard new != reading else {
            return
        }
        reading = new
        rows = Rows(new)
        if let planOutcome, new.definitions.plans.first(where: { $0.id == planOutcome.planID }) != planOutcome.report.plan {
            self.planOutcome = nil
        }
    }
}
#endif
