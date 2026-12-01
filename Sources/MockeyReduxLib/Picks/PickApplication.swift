/// A pick names its service by the identifier of that service. Of several services with one identifier, the
/// first counts, as the first of several definitions with one name counts for a plan.
extension Definitions {
    /// Returns the service with the identifier, or `nil` when the definitions hold no such service. Of
    /// several services with the identifier, it is the one that the definitions list first.
    public func service(_ id: ServiceID) -> Service? {
        services.first { $0.id == id }
    }

    /// Returns these definitions with the picks applied.
    ///
    /// Each service that has picks gets the settings that were picked for it, and it keeps every setting that
    /// was not picked. Every service without a pick stays as it is, and so does everything else that the
    /// definitions hold.
    ///
    /// A pick for a service that the definitions do not hold is left out. A default scenario that is no
    /// scenario of its service is left out as well, and the other settings that were picked for that service
    /// count all the same. Picks that were made for these definitions name nothing of that kind.
    func applying(_ picks: Picks) -> Definitions {
        var services = services
        for (id, picked) in picks.settings {
            guard let place = services.firstIndex(where: { $0.id == id }) else {
                continue
            }
            services[place] = services[place].with(picked)
        }
        return Definitions(services: services, plans: plans, twists: twists, settings: settings)
    }
}

extension Service {
    /// Returns whether one of the scenarios of the service has the identifier.
    func hasScenario(_ id: ScenarioID) -> Bool {
        scenarios.contains { $0.id == id }
    }

    /// Returns a copy of the service with the picked settings. A setting that was not picked is that of this
    /// service, and so is the default scenario when the picked one is no scenario of the service.
    func with(_ picked: PickedSettings) -> Service {
        let pickedScenarioID = picked.defaultScenarioID.flatMap { hasScenario($0) ? $0 : nil }
        return with(
            responseMode: picked.responseMode ?? responseMode,
            delayMillis: picked.delayMillis ?? delayMillis,
            defaultScenarioID: pickedScenarioID ?? defaultScenarioID
        )
    }
}
