#if os(iOS)
#if DEBUG
@testable import DeviceMockey
import DeviceMockeyLib
import Testing

/// The data of the previews: what its definitions hold, and what is picked in its stores. The previews of the
/// screens count on it.
struct PreviewDataTests {
    private let definitions = PreviewData.definitions

    // The definitions

    @Test func theDefinitionsHoldAServiceThatIsHandledInEachOfTheThreeResponseModes() {
        let modes = Set(definitions.services.map(\.effectiveResponseMode))

        #expect(modes == Set(ResponseMode.allCases))
    }

    @Test func theDefinitionsHoldAServiceWithoutScenarios() {
        #expect(definitions.services.contains { $0.scenarios.isEmpty })
        #expect(definitions.service(PreviewData.ordersID)?.scenarios.isEmpty == true)
    }

    @Test func theDefinitionsHoldAServiceWhoseNameHasSixtyCharacters() {
        #expect(definitions.services.contains { $0.name.count == 60 })
    }

    @Test func theDefinitionsHoldADefaultPlan() {
        #expect(definitions.defaultPlan?.id == PreviewData.goldPathID)
    }

    @Test func theDefinitionsHoldAPlanWithAnItemForAServiceThatDoesNotExist() throws {
        let names = Set(definitions.services.map(\.name))
        let errorPath = try #require(definitions.plans.first { $0.id == PreviewData.errorPathID })

        #expect(errorPath.items.contains { names.contains($0.serviceName) == false })
    }

    @Test func theDefinitionsHoldAPlanWithoutItems() {
        #expect(definitions.plans.contains { $0.items.isEmpty })
    }

    @Test func theServiceWithEverythingHasADescriptionTwoRealURLsATagAndAnErrorScenario() throws {
        let customers = try #require(definitions.service(PreviewData.customersID))

        #expect(customers.description != nil)
        #expect(customers.realURLs.count == 2)
        #expect(customers.defaultRealURLIndex == 1)
        #expect(customers.tags.isEmpty == false)
        #expect(customers.errorScenario != nil)
        #expect(customers.scenarios.contains { $0.methodRestriction != nil && $0.delayMillis > 0 })
    }

    @Test func theDefinitionsWithoutPlansHoldTheSameServicesAndNoPlan() {
        #expect(PreviewData.definitionsWithoutPlans.services == definitions.services)
        #expect(PreviewData.definitionsWithoutPlans.plans.isEmpty)
    }

    @Test func theDefinitionsWithSharedIdentifiersGiveOneIdentifierToTwoServicesTwoScenariosAndTwoPlans() throws {
        let shared = PreviewData.definitionsWithSharedIdentifiers
        let rows = Rows(StoreReading(definitions: shared, picks: .empty))
        let scenarios = try #require(rows.detail(of: PreviewData.customersID)).scenarios

        #expect(rows.services.filter { $0.id.isFirst == false }.count == 1)
        #expect(scenarios.filter { $0.canBeChosen == false }.count == 1)
        #expect(rows.plans.filter { $0.canBeUsed == false }.count == 1)
    }

    // The stores

    @Test func aStoreInWhichNothingIsPickedStatesNoPick() async {
        let reading = await PreviewData.reading()

        #expect(reading.picks.isEmpty)
        #expect(reading.definitions.services.map(\.name) == definitions.services.map(\.name))
    }

    @Test func aStoreWithPicksStatesAPickForTwoServices() async throws {
        let reading = await PreviewData.reading(picked: .settings)

        #expect(reading.picks.settings.count >= 2)
        let customers = try #require(reading.picks.settings[PreviewData.customersID])
        #expect(customers.defaultScenarioID != nil)
        #expect(customers.responseMode != nil)
        #expect(customers.delayMillis != nil)
        #expect(reading.picks.settings[PreviewData.ordersID]?.delayMillis != nil)
        #expect(Rows(reading).picks.flatMap(\.settings).contains { $0.planChangedSince } == false)
    }

    @Test func aStoreWithPicksThatAPlanChangedStatesAnotherValueForEveryPickedSetting() async {
        let reading = await PreviewData.reading(picked: .settingsThatAPlanChanged)
        let settings = Rows(reading).picks.flatMap(\.settings)

        #expect(settings.count == 4)
        #expect(settings.contains { $0.planChangedSince == false } == false)
    }

    @Test func everyPlanOfTheDefinitionsCanBeAppliedAndPickedInAStore() async throws {
        let store = await PreviewData.store()

        for plan in definitions.plans {
            try await store.applyPlan(plan.id)
            try await store.pickPlan(plan.id)
        }
    }
}
#endif
#endif
