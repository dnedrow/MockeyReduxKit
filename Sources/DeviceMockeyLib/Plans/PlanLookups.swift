import Foundation

/// A plan refers to its services and to their scenarios by name, and a caller can name the plan that it wants
/// applied. Names are found here as Mockey Redux finds them: without regard to letter case and to the
/// whitespace around them. Of several definitions with one name, the first counts.
extension String {
    /// Returns whether the two texts are the same name: the same text, without regard to letter case and to
    /// the whitespace around either of them.
    func isSameName(as other: String) -> Bool {
        trimmingCharacters(in: .whitespacesAndNewlines)
            .equalsIgnoringCase(other.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

extension Definitions {
    /// Returns the plan with the identifier, or `nil` when the definitions hold no such plan.
    func plan(_ id: PlanID) -> Plan? {
        plans.first { $0.id == id }
    }

    /// Returns the plan that the name refers to, or `nil` when no plan has that name. Of several plans with
    /// the name, it is the one that the definitions list first.
    func plan(named name: String) -> Plan? {
        plans.first { $0.name.isSameName(as: name) }
    }

    /// The default plan: the plan that the settings designate, or `nil` when they designate none, or one that
    /// the definitions do not hold.
    ///
    /// - Complexity: O(*n*), where *n* is the number of plans.
    public var defaultPlan: Plan? {
        settings.defaultPlanID.flatMap { plan($0) }
    }

    /// Returns the service that the name refers to, as a plan item names a service, or `nil` when no service
    /// has that name. Of several services with the name, it is the one that the definitions list first.
    func service(named name: String) -> Service? {
        services.first { $0.name.isSameName(as: name) }
    }
}

extension Service {
    /// Returns the scenario of the service that the name refers to, as a plan item names a scenario, or `nil`
    /// when the service has no scenario of that name. Of several scenarios with the name, it is the one that
    /// the service lists first.
    func scenario(named name: String) -> Scenario? {
        scenarios.first { $0.name.isSameName(as: name) }
    }
}
