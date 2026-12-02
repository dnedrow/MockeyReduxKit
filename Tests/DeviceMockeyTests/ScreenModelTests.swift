#if os(iOS)
@testable import DeviceMockey
import DeviceMockeyLib
import Observation
import os
import Testing

/// The model of the screens with a store, for the requirements "A view for a definition store", "A screen
/// whose service is gone", "When the screens read the store", and "A failure is shown, and the screens show
/// what the store holds" of the specification `screen-navigation`, "Picking the default scenario" of
/// `service-screens`, "Applying a plan", "Picking a plan", and "The outcome of a plan" of `plans-screen`, and
/// "Taking all picks back" of `picks-screen`.
///
/// Each test uses a store with in-memory storage, or with storage that refuses to save a record of picks.
@MainActor
struct ScreenModelTests {
    private let customers: ServiceID
    private let orders: ServiceID

    init() throws {
        customers = try Sample.customersID()
        orders = try Sample.ordersID()
    }

    // A view for a definition store

    /// The scenario "Store with definitions".
    @Test func theModelShowsTheServicesOfItsStoreAfterItReadTheStore() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers(), Sample.orders()]))
        let model = ScreenModel(store: store)

        #expect(model.hasRead == false)
        #expect(model.rows.services.isEmpty)

        await model.refresh()

        #expect(model.hasRead)
        #expect(model.definitions.services.map(\.name) == ["Customers", "Orders"])
        #expect(model.rows.services.map(\.name) == ["Customers", "Orders"])
    }

    /// The scenario "Store without definitions": the model has read the store, and it has no row for any of
    /// the three first screens, so each of them says what it is missing.
    @Test func theModelHasNoRowAfterItReadAStoreWithoutDefinitions() async throws {
        let model = try await Sample.model(for: DefinitionStore())

        #expect(model.hasRead)
        #expect(model.rows.services.isEmpty)
        #expect(model.rows.plans.isEmpty)
        #expect(model.rows.picks.isEmpty)
    }

    /// The scenario "Showing the view changes nothing".
    @Test func readingTheStoreChangesNothingAndGivesTheStorageNothing() async throws {
        let definitions = try Sample.definitions([Sample.customers(), Sample.orders()], plans: [Sample.goldPath()])
        let storage = RecordingStorage(holding: definitions)
        let store = try DefinitionStore(storage: storage)
        let before = await store.reading()
        let model = ScreenModel(store: store)

        await model.refresh()
        await model.refresh()
        await model.refresh()

        #expect(await store.reading() == before)
        #expect(model.reading == before)
        #expect(storage.saves.isEmpty)
        #expect(storage.recordSaves.isEmpty)
    }

    @Test func aModelThatIsCreatedWithAReadingShowsThatReading() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers()]))
        let reading = await store.reading()

        let model = ScreenModel(store: store, reading: reading)

        #expect(model.hasRead)
        #expect(model.reading == reading)
        #expect(model.rows == Rows(reading))
    }

    @Test func theModelSaysWhichServicesTheDefinitionsHold() async throws {
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers()])))

        #expect(model.holds(customers))
        #expect(model.holds(orders) == false)
    }

    // When the screens read the store

    /// The scenario "Change that a screen makes".
    @Test func aPickOfTheScreensShowsWithoutAnotherReading() async throws {
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers(mode: .proxy)])))

        let picked = await model.pickResponseMode(.static, for: customers)

        #expect(picked)
        #expect(model.failure == nil)
        #expect(model.definitions.service(customers)?.responseMode == .static)
        #expect(model.rows.services.map(\.mode) == [.static])
        #expect(model.picks.settings[customers]?.responseMode == .static)
    }

    /// The scenarios "Change that the app makes" and "Pulling down on a list".
    @Test func aChangeOfTheAppShowsAfterTheNextReadingAndNotBefore() async throws {
        let plan = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", responseMode: .proxy)])
        let store = try Sample.store(Sample.definitions([Sample.customers(mode: .static)], plans: [plan]))
        let model = await Sample.model(for: store)

        try await store.applyPlan(plan.id)

        #expect(model.rows.services.map(\.mode) == [.static])

        await model.refresh()

        #expect(model.rows.services.map(\.mode) == [.proxy])
    }

    @Test func aReadingThatStatesWhatTheModelShowsInvalidatesNoScreen() async throws {
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers()])))
        let changed = OSAllocatedUnfairLock(initialState: false)
        withObservationTracking {
            _ = model.reading
            _ = model.rows
            _ = model.hasRead
        } onChange: {
            changed.withLock { $0 = true }
        }

        await model.refresh()

        #expect(changed.withLock { $0 } == false)
    }

    // A screen whose service is gone

    /// The scenario "Service that an import changed": the model still holds the service, so the view leaves
    /// its screen on the stack, and the screen shows the service as the import states it.
    @Test func aServiceThatAnImportChangedIsStillHeldAndIsShownAsTheImportStatesIt() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers(delay: 100)]))
        let model = await Sample.model(for: store)
        let router = Router()
        router.show(.serviceSettings(customers), in: .services)
        try await store.importDocument(Sample.document(Sample.definitions([Sample.customers(delay: 250)])))

        await model.refresh()
        router.prune(keeping: model.holds)

        #expect(router.servicesPath == [.serviceSettings(customers)])
        #expect(model.rows.detail(of: customers)?.delay.value == 250)
    }

    /// The scenario "Service that lost its scenarios" of `service-screens`: the model still holds the service,
    /// so its Scenarios screen stays, and the service has no scenario to list.
    @Test func aServiceThatLostItsScenariosIsStillHeldAndHasNoScenarioToList() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers()]))
        let model = await Sample.model(for: store)
        let router = Router()
        router.show(.serviceSettings(customers), in: .services)
        router.show(.scenarios(customers), in: .services)
        let withoutScenarios = try Sample.customers(defaultScenario: nil, scenarios: [])
        try await store.importDocument(Sample.document(Sample.definitions([withoutScenarios])))

        await model.refresh()
        router.prune(keeping: model.holds)

        #expect(router.servicesPath == [.serviceSettings(customers), .scenarios(customers)])
        let detail = try #require(model.rows.detail(of: customers))
        #expect(detail.hasScenarios == false)
        #expect(detail.scenarios.isEmpty)
        #expect(Texts.hasNoScenario(serviceName: detail.name) == "Customers has no scenario.")
    }

    // The three picks

    @Test func aDelayAndADefaultScenarioArePickedForTheirService() async throws {
        let gold = try Sample.scenarioID("gold")
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers(), Sample.orders()])))

        let pickedDelay = await model.pickDelay(milliseconds: 500, for: customers)
        let pickedScenario = await model.pickDefaultScenario(gold, for: customers)

        #expect(pickedDelay)
        #expect(pickedScenario)
        let service = try #require(model.definitions.service(customers))
        #expect(service.delayMillis == 500)
        #expect(service.defaultScenario?.name == "gold")
        #expect(model.picks.settings[customers]?.delayMillis == 500)
        #expect(model.picks.settings[customers]?.defaultScenarioID == gold)
        #expect(model.picks.settings[orders] == nil)
    }

    /// The scenario "The default scenario is chosen" of `service-screens`.
    @Test func theDefaultScenarioCanBePickedAndIsThenMarkedAsPicked() async throws {
        let silver = try Sample.scenarioID("silver")
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers()])))

        let picked = await model.pickDefaultScenario(silver, for: customers)

        #expect(picked)
        #expect(model.picks.settings[customers]?.defaultScenarioID == silver)
        let scenarios = try #require(model.rows.detail(of: customers)).scenarios
        #expect(scenarios.map(\.name) == ["silver", "gold"])
        #expect(scenarios.map(\.isDefault) == [true, false])
        #expect(scenarios.map(\.isPicked) == [true, false])
    }

    /// The scenario "Service in another mode" of `service-screens`.
    @Test func aDefaultScenarioThatIsPickedLeavesTheResponseModeOfItsService() async throws {
        let gold = try Sample.scenarioID("gold")
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers(mode: .dynamic)])))

        let picked = await model.pickDefaultScenario(gold, for: customers)

        #expect(picked)
        let detail = try #require(model.rows.detail(of: customers))
        #expect(detail.scenarios.filter(\.isDefault).map(\.name) == ["gold"])
        #expect(detail.handledMode == .dynamic)
        #expect(model.picks.settings[customers]?.responseMode == nil)
    }

    // A failure is shown, and the screens show what the store holds

    /// The scenario "Pick that cannot be saved".
    @Test func aPickThatCannotBeSavedIsAFailureAndTheModelShowsWhatTheStoreHolds() async throws {
        let definitions = try Sample.definitions([Sample.customers(delay: 250)])
        let store = try DefinitionStore(storage: RecordingStorage(holding: definitions, refusesToSaveRecords: true))
        let model = await Sample.model(for: store)

        let picked = await model.pickDelay(milliseconds: 500, for: customers)

        #expect(picked == false)
        #expect(model.failure == Failure(title: Texts.couldNotPickDelay, message: RecordingStorage.refusal))
        #expect(model.rows.detail(of: customers)?.delay.value == 250)
        #expect(model.picks.isEmpty)
    }

    /// The scenario "Service that is gone".
    @Test func aPickForAServiceThatIsGoneIsAFailureAndTheModelShowsTheImportedDefinitions() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers()]))
        let model = await Sample.model(for: store)
        try await store.importDocument(Sample.document(Sample.definitions([Sample.orders()])))

        let picked = await model.pickResponseMode(.static, for: customers)

        #expect(picked == false)
        #expect(model.failure?.title == Texts.couldNotPickResponseMode)
        #expect(model.failure?.message == ServiceNotFound(id: customers).localizedDescription)
        #expect(model.rows.services.map(\.name) == ["Orders"])
        #expect(model.holds(customers) == false)
    }

    /// The view drops the screens of a service that is gone when the reading changes, and it shows a failure
    /// in an alert. A navigation stack loses a change to its path that arrives while an alert is on its way
    /// in, so the model has read the store when it states the failure.
    @Test func aFailureIsStatedWhenTheModelHasReadTheStoreAgain() async throws {
        let store = try Sample.store(Sample.definitions([Sample.customers()]))
        let model = await Sample.model(for: store)
        try await store.importDocument(Sample.document(Sample.definitions([Sample.orders()])))
        let heldCustomersWhenStated = OSAllocatedUnfairLock<Bool?>(initialState: nil)
        withObservationTracking {
            _ = model.failure
        } onChange: { [customers] in
            let held = MainActor.assumeIsolated { model.holds(customers) }
            heldCustomersWhenStated.withLock { $0 = held }
        }

        await model.pickResponseMode(.static, for: customers)

        #expect(model.failure != nil)
        #expect(heldCustomersWhenStated.withLock { $0 } == false)
    }

    @Test func aScenarioThatTheServiceDoesNotHaveIsAFailure() async throws {
        let platinum = try Sample.scenarioID("platinum")
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers()])))

        let picked = await model.pickDefaultScenario(platinum, for: customers)

        #expect(picked == false)
        #expect(model.failure?.title == Texts.couldNotPickDefaultScenario)
        #expect(model.failure?.message == ScenarioNotFound(id: platinum, serviceID: customers).localizedDescription)
        #expect(model.picks.isEmpty)
    }

    /// The scenario "Plan that is gone", for a plan that is applied and for one that is picked.
    @Test(arguments: [PlanOutcome.Kind.applied, .picked])
    func aPlanThatIsGoneIsAFailureAndTheModelShowsThePlansOfTheImportedDocument(kind: PlanOutcome.Kind) async throws {
        let errorPath = try Sample.errorPath(items: [PlanItem(serviceName: "Customers")])
        let store = try Sample.store(Sample.definitions([Sample.customers()], plans: [errorPath]))
        let model = await Sample.model(for: store)
        try await store.importDocument(Sample.document(Sample.definitions([Sample.customers()], plans: [Sample.goldPath()])))

        switch kind {
        case .applied: await model.applyPlan(errorPath.id)
        case .picked: await model.pickPlan(errorPath.id)
        }

        let title = kind == .applied ? Texts.couldNotApplyPlan : Texts.couldNotPickPlan
        let message = PlanNotFound.identifier(errorPath.id).localizedDescription
        #expect(model.failure == Failure(title: title, message: message))
        #expect(model.rows.plans.map(\.name) == ["Gold path"])
        #expect(model.planOutcome == nil)
    }

    /// The scenario "Reset that cannot be saved".
    @Test func aResetThatCannotBeSavedIsAFailureAndThePicksStay() async throws {
        let storage = try RecordingStorage(holding: Sample.definitions([Sample.customers()]))
        let model = try await Sample.model(for: DefinitionStore(storage: storage))
        await model.pickDelay(milliseconds: 500, for: customers)
        storage.stopSavingRecords()

        await model.resetPicks()

        #expect(model.failure == Failure(title: Texts.couldNotResetPicks, message: RecordingStorage.refusal))
        #expect(model.picks.settings[customers]?.delayMillis == 500)
        #expect(model.rows.picks.map(\.serviceName) == ["Customers"])
        #expect(model.rows.picks.first?.settings.map(\.value) == [.delay(milliseconds: 500)])
    }

    @Test func aFailureStaysUntilItIsCleared() async throws {
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.orders()])))
        await model.pickResponseMode(.static, for: customers)

        await model.refresh()

        #expect(model.failure != nil)

        model.failure = nil
        await model.refresh()

        #expect(model.failure == nil)
    }

    // Applying and picking a plan

    /// The scenario "A plan is applied" of `plans-screen`.
    @Test func applyingAPlanChangesTheDefinitionsAndPicksNothing() async throws {
        let errorPath = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", responseMode: .proxy)])
        let store = try Sample.store(Sample.definitions([Sample.customers(mode: .static)], plans: [errorPath]))
        let model = await Sample.model(for: store)

        await model.applyPlan(errorPath.id)

        #expect(model.failure == nil)
        #expect(model.definitions.service(customers)?.responseMode == .proxy)
        #expect(model.rows.services.map(\.mode) == [.proxy])
        #expect(model.picks.isEmpty)
        #expect(await store.picks.isEmpty)
    }

    /// The scenario "A plan is picked" of `plans-screen`.
    @Test func pickingAPlanChangesTheDefinitionsAndRemembersTheSettingsOfItsItems() async throws {
        let item = PlanItem(serviceName: "Customers", scenarioName: "silver", responseMode: .dynamic, delayMillis: 70)
        let errorPath = try Sample.errorPath(items: [item])
        let customersBefore = try Sample.customers(mode: .static, delay: 250, defaultScenario: "gold")
        let model = try await Sample.model(for: Sample.store(Sample.definitions([customersBefore], plans: [errorPath])))

        await model.pickPlan(errorPath.id)

        #expect(model.failure == nil)
        let service = try #require(model.definitions.service(customers))
        #expect(service.responseMode == .dynamic)
        #expect(service.defaultScenario?.name == "silver")
        #expect(service.delayMillis == 70)
        let picked = try #require(model.picks.settings[customers])
        #expect(try picked.defaultScenarioID == Sample.scenarioID("silver"))
        #expect(picked.responseMode == .dynamic)
        #expect(picked.delayMillis == 70)
    }

    // The outcome of a plan

    /// The scenario "Plan that was applied completely".
    @Test func theOutcomeOfAPlanOfWhichEverythingWasAppliedSaysSo() async throws {
        let goldPath = try Sample.goldPath()
        let definitions = try Sample.definitions([Sample.customers(), Sample.orders()], plans: [goldPath])
        let model = try await Sample.model(for: Sample.store(definitions))

        #expect(model.planOutcome == nil)

        await model.applyPlan(goldPath.id)

        let outcome = try #require(model.planOutcome)
        #expect(outcome.planID == goldPath.id)
        #expect(outcome.kind == .applied)
        #expect(outcome.isComplete)
        #expect(outcome.title == Texts.planWasApplied)
        #expect(outcome.sentences == [Texts.everyItemWasApplied])
    }

    /// The scenario "Plan with items that could not be applied".
    @Test func theOutcomeNamesTheSkippedItemsAndTheScenarioNamesThatNamedNoScenario() async throws {
        let errorPath = try Sample.errorPath(items: [
            PlanItem(serviceName: "Shipping"),
            PlanItem(serviceName: "Customers", scenarioName: "platinum")
        ])
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers()], plans: [errorPath])))

        await model.pickPlan(errorPath.id)

        let outcome = try #require(model.planOutcome)
        #expect(outcome.planID == errorPath.id)
        #expect(outcome.kind == .picked)
        #expect(outcome.isComplete == false)
        #expect(outcome.title == Texts.planWasPicked)
        #expect(outcome.sentences == [
            Texts.skippedItem(serviceName: "Shipping"),
            Texts.unresolvedScenario(scenarioName: "platinum", serviceName: "Customers")
        ])
        #expect(outcome.detail.contains("Shipping"))
        #expect(outcome.detail.contains("platinum names no scenario of Customers"))
    }

    /// The scenario "Another plan afterwards".
    @Test func theOutcomeIsThatOfThePlanThatWasAppliedOrPickedLast() async throws {
        let goldPath = try Sample.goldPath()
        let errorPath = try Sample.errorPath(items: [PlanItem(serviceName: "Shipping")])
        let definitions = try Sample.definitions([Sample.customers(), Sample.orders()], plans: [goldPath, errorPath])
        let model = try await Sample.model(for: Sample.store(definitions))
        await model.pickPlan(errorPath.id)

        await model.applyPlan(goldPath.id)

        let outcome = try #require(model.planOutcome)
        #expect(outcome.planID == goldPath.id)
        #expect(outcome.kind == .applied)
        #expect(outcome.isComplete)
    }

    @Test func theOutcomeStaysWhileTheDefinitionsHoldThePlanAsItWasApplied() async throws {
        let goldPath = try Sample.goldPath()
        let definitions = try Sample.definitions([Sample.customers(), Sample.orders()], plans: [goldPath])
        let model = try await Sample.model(for: Sample.store(definitions))
        await model.applyPlan(goldPath.id)

        await model.pickDelay(milliseconds: 500, for: customers)
        await model.resetPicks()

        #expect(model.planOutcome?.planID == goldPath.id)
    }

    @Test func theOutcomeIsDroppedWhenTheDefinitionsHoldAnotherPlanWithItsIdentifier() async throws {
        let goldPath = try Sample.goldPath()
        let store = try Sample.store(Sample.definitions([Sample.customers(), Sample.orders()], plans: [goldPath]))
        let model = await Sample.model(for: store)
        await model.applyPlan(goldPath.id)
        let other = try Sample.plan("Gold path", id: "plan-gold", items: [PlanItem(serviceName: "Orders")])

        try await store.importDocument(Sample.document(Sample.definitions([Sample.customers(), Sample.orders()], plans: [other])))
        await model.refresh()

        #expect(model.planOutcome == nil)
    }

    @Test func aPlanThatCouldNotBeAppliedLeavesTheOutcomeOfThePlanBeforeIt() async throws {
        let goldPath = try Sample.goldPath()
        let model = try await Sample.model(for: Sample.store(Sample.definitions([Sample.customers()], plans: [goldPath])))
        await model.applyPlan(goldPath.id)

        try await model.applyPlan(Sample.errorPathID())

        #expect(model.failure?.title == Texts.couldNotApplyPlan)
        #expect(model.planOutcome?.planID == goldPath.id)
    }

    // Taking all picks back

    /// The scenario "Reset is confirmed" of `picks-screen`.
    @Test func aResetTakesAllPicksBack() async throws {
        let imported = try Sample.definitions([
            Sample.customers(mode: .static, defaultScenario: "gold"),
            Sample.orders(delay: 0)
        ])
        let store = try Sample.store(.empty)
        try await store.importDocument(Sample.document(imported))
        let model = await Sample.model(for: store)
        try await model.pickDefaultScenario(Sample.scenarioID("silver"), for: customers)
        await model.pickDelay(milliseconds: 500, for: orders)

        #expect(model.rows.picks.count == 2)

        await model.resetPicks()

        #expect(model.failure == nil)
        #expect(model.picks.isEmpty)
        #expect(model.rows.picks.isEmpty)
        #expect(model.rows.services.map(\.defaultScenarioName) == ["gold", nil])
        #expect(model.rows.services.map(\.hasDelay) == [true, false])
        #expect(model.definitions.service(orders)?.delayMillis == 0)
    }

    /// The scenario "A plan that was applied stays" of `picks-screen`.
    @Test func aResetLeavesWhatAnAppliedPlanGaveToServices() async throws {
        let errorPath = try Sample.errorPath(items: [PlanItem(serviceName: "Customers", responseMode: .proxy)])
        let services = try [
            Sample.customers(mode: .static),
            Sample.orders(mode: .dynamic, scenarios: [Sample.scenario("ok")])
        ]
        let model = try await Sample.model(for: Sample.store(Sample.definitions(services, plans: [errorPath])))
        await model.applyPlan(errorPath.id)
        await model.pickResponseMode(.static, for: orders)

        #expect(model.rows.services.map(\.mode) == [.proxy, .static])

        await model.resetPicks()

        #expect(model.rows.services.map(\.mode) == [.proxy, .dynamic])
        #expect(model.picks.isEmpty)
    }
}
#endif
