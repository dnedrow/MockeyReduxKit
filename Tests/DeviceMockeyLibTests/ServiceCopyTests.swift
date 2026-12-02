@testable import DeviceMockeyLib
import Testing

/// The copy of a service that a plan makes: a service with another response mode, delay, and default
/// scenario, and with every other attribute as it was.
struct ServiceCopyTests {
    /// The service `Customers` of `full.json`.
    private let customers: Service

    /// The service `Customers` with the settings of some plan.
    private let copy: Service

    init() throws {
        customers = try Sample.customers()
        copy = try customers.with(responseMode: .proxy, delayMillis: 7, defaultScenarioID: .named("scn-rules"))
    }

    @Test func theSampleServiceHasNoAttributeAtItsDefaultValue() {
        let plain = Service(id: customers.id, name: customers.name, mockURL: customers.mockURL)

        #expect(customers.description != plain.description)
        #expect(customers.realURLs != plain.realURLs)
        #expect(customers.defaultRealURLIndex != plain.defaultRealURLIndex)
        #expect(customers.responseMode != plain.responseMode)
        #expect(customers.delayMillis != plain.delayMillis)
        #expect(customers.tags != plain.tags)
        #expect(customers.scenarios != plain.scenarios)
        #expect(customers.defaultScenarioID != plain.defaultScenarioID)
        #expect(customers.errorScenarioID != plain.errorScenarioID)
        #expect(customers.requestRules != plain.requestRules)
        #expect(customers.requestRulesEnabled != plain.requestRulesEnabled)
        #expect(customers.inspectorName != plain.inspectorName)
        #expect(customers.responseSchema != plain.responseSchema)
        #expect(customers.responseSchemaEnabled != plain.responseSchemaEnabled)
    }

    @Test func aCopyHasTheGivenResponseModeDelayAndDefaultScenario() {
        #expect(copy.responseMode == .proxy)
        #expect(copy.delayMillis == 7)
        #expect(copy.defaultScenarioID?.rawValue == "scn-rules")
        #expect(copy != customers)
    }

    @Test func aCopyDiffersFromTheOriginalInThoseThreeAttributesOnly() {
        #expect(copy.id == customers.id)
        #expect(copy.name == customers.name)
        #expect(copy.mockURL == customers.mockURL)
        #expect(copy.description == customers.description)
        #expect(copy.realURLs == customers.realURLs)
        #expect(copy.defaultRealURLIndex == customers.defaultRealURLIndex)
        #expect(copy.tags == customers.tags)
        #expect(copy.scenarios == customers.scenarios)
        #expect(copy.errorScenarioID == customers.errorScenarioID)
        #expect(copy.requestRules == customers.requestRules)
        #expect(copy.requestRulesEnabled == customers.requestRulesEnabled)
        #expect(copy.inspectorName == customers.inspectorName)
        #expect(copy.responseSchema == customers.responseSchema)
        #expect(copy.responseSchemaEnabled == customers.responseSchemaEnabled)
    }

    @Test func aCopyWithTheSettingsOfTheOriginalIsTheOriginal() {
        let back = copy.with(
            responseMode: customers.responseMode,
            delayMillis: customers.delayMillis,
            defaultScenarioID: customers.defaultScenarioID
        )

        #expect(back == customers)
    }

    @Test func aCopyCanHaveNoDefaultScenario() {
        let undesignated = customers.with(responseMode: .static, delayMillis: 0, defaultScenarioID: nil)

        #expect(undesignated.defaultScenarioID == nil)
        #expect(undesignated.scenarios == customers.scenarios)
    }
}
