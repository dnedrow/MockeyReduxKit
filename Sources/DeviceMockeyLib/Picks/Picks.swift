/// The settings that were picked for one service. A setting that was not picked is `nil`.
///
/// A pick is one of the settings that a plan gives to a service: the default scenario, the response mode, or
/// the delay. Whatever was not picked is left to the definitions and to the plans that are applied to them.
///
/// The settings can be read and not changed. They are picked with a ``DefinitionStore``, which states them in
/// its ``DefinitionStore/picks``.
public struct PickedSettings: Hashable, Sendable {
    /// The identifier of the scenario that was picked as the default scenario, or `nil` when none was picked.
    public internal(set) var defaultScenarioID: ScenarioID?

    /// The response mode that was picked, or `nil` when none was picked.
    public internal(set) var responseMode: ResponseMode?

    /// The delay of a response in milliseconds that was picked, or `nil` when none was picked.
    public internal(set) var delayMillis: Int?

    /// Whether no setting was picked.
    var isEmpty: Bool {
        defaultScenarioID == nil && responseMode == nil && delayMillis == nil
    }

    /// Returns these settings with every setting of the later pick in the place of the same setting here. A
    /// setting that the later pick does not state stays as it is.
    func replaced(by later: PickedSettings) -> PickedSettings {
        PickedSettings(
            defaultScenarioID: later.defaultScenarioID ?? defaultScenarioID,
            responseMode: later.responseMode ?? responseMode,
            delayMillis: later.delayMillis ?? delayMillis
        )
    }
}

/// A pick for one service: the service, and the settings that are picked for it.
struct ServicePick: Hashable, Sendable {
    /// The identifier of the service.
    let service: ServiceID

    /// The settings that are picked for the service.
    let settings: PickedSettings
}

/// The picks of a definition store: for each service that has a pick, the settings that were picked for it.
///
/// A pick is remembered for the setting that it names, and for nothing else. A later pick of the same setting
/// of the same service takes the place of the earlier one, and every other pick stays as it is.
///
/// A store states its picks in ``DefinitionStore/picks``. The picks can be read and not changed: a pick is made
/// with the store, and ``DefinitionStore/resetPicks()`` and an import take all picks back.
public struct Picks: Hashable, Sendable {
    /// The picked settings of each service that has a pick, under the identifier of that service. A service
    /// without a pick has no entry.
    public private(set) var settings: [ServiceID: PickedSettings] = [:]

    /// No picks.
    public static let empty = Picks()

    /// Whether nothing is picked.
    public var isEmpty: Bool {
        settings.isEmpty
    }

    /// Adds the settings to the picks of the service. A setting that was picked for the service before is
    /// replaced, and every other pick stays as it is. Settings that state nothing add nothing.
    mutating func add(_ picked: PickedSettings, for service: ServiceID) {
        guard picked.isEmpty == false else {
            return
        }
        settings[service] = (settings[service] ?? PickedSettings()).replaced(by: picked)
    }

    /// Adds the picks in their order, so of several picks of one setting of one service the last one counts.
    mutating func add(_ picks: [ServicePick]) {
        for pick in picks {
            add(pick.settings, for: pick.service)
        }
    }
}
