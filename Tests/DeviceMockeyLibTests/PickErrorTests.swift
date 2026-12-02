import DeviceMockeyLib
import Foundation
import Testing

/// The errors of a pick that names no service, or no scenario of its service. Their descriptions are the
/// sentences of Mockey Redux for an update of a service.
struct PickErrorTests {
    @Test func aServiceThatIsNotFoundStatesTheIdentifierThatNoServiceHas() throws {
        let failure = try ServiceNotFound(id: .named("svc-gone"))

        #expect(failure.id.rawValue == "svc-gone")
        #expect(failure.description == "No service has the identifier svc-gone.")
        #expect(failure.errorDescription == failure.description)
        #expect(failure.localizedDescription == failure.description)
        #expect("\(failure)" == failure.description)
    }

    @Test func aScenarioThatIsNotFoundStatesTheIdentifierThatNoScenarioOfTheServiceHas() throws {
        let failure = try ScenarioNotFound(id: .named("scn-gone"), serviceID: .named("svc-customers"))

        #expect(failure.id.rawValue == "scn-gone")
        #expect(failure.serviceID.rawValue == "svc-customers")
        #expect(failure.description == "The service has no scenario with the identifier scn-gone.")
        #expect(failure.errorDescription == failure.description)
        #expect(failure.localizedDescription == failure.description)
        #expect("\(failure)" == failure.description)
    }

    @Test func errorsAreEqualWhenTheyStateTheSameIdentifiers() throws {
        #expect(try ServiceNotFound(id: .named("svc-gone")) == ServiceNotFound(id: .named("svc-gone")))
        #expect(try ServiceNotFound(id: .named("svc-gone")) != ServiceNotFound(id: .named("svc-other")))
        #expect(
            try ScenarioNotFound(id: .named("scn-gone"), serviceID: .named("svc-a"))
                != ScenarioNotFound(id: .named("scn-gone"), serviceID: .named("svc-b"))
        )
    }
}
