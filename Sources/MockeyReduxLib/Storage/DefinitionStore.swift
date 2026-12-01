import Foundation

/// Holds the current definitions, and keeps what lasts from one launch of an app to the next in its storage:
/// the definitions of the last import, and the picks that were made since.
///
/// A store starts with the definitions of its storage, and an import puts the definitions of a document in
/// the place of all current definitions. Both are a load, and a load applies the default plan of what it
/// loads. A start applies the picks of its storage after that.
///
/// Two kinds of change follow a load, and the store keeps them apart:
///
/// - A caller applies a plan of the current definitions with ``applyPlan(_:)`` or ``applyPlan(named:)``. A
///   plan changes the current definitions only. Nothing of it is saved, so it is gone at the next launch.
/// - A caller picks a setting of one service with ``pickDefaultScenario(_:for:)``,
///   ``pickResponseMode(_:for:)``, or ``pickDelay(milliseconds:for:)``, or the settings of a plan with
///   ``pickPlan(_:)`` or ``pickPlan(named:)``. A pick is remembered: the storage keeps it beside the
///   definitions, and it counts again at the next launch. ``resetPicks()`` takes all picks back, and
///   ``picks`` states what is picked.
///
/// The storage holds the definitions as they were imported, and a pick never changes them. An import saves
/// the definitions of its document first and makes them current afterwards, and a pick is saved before it
/// takes effect. Imports, plans, and picks take effect one after the other.
public actor DefinitionStore {
    /// The current definitions.
    ///
    /// A value that was read does not change: an import, a plan, and a pick give the store a new value.
    public private(set) var definitions: Definitions

    /// The picks that count: for each service that has a pick, the settings that were picked for it. They
    /// are the picks of the storage at the start, and the ones that were made since.
    ///
    /// A value that was read does not change: a pick, the pick of a plan, ``resetPicks()``, and an import
    /// give the store a new value. A plan that a caller applies leaves the picks as they are, also where it
    /// changes a picked setting in ``definitions``.
    public private(set) var picks: Picks

    /// How many changes took effect: every import, every plan that a caller applied, every pick, and every
    /// time the picks were taken back. Whoever compiles something from the definitions keeps it for one
    /// revision, and compiles again for the next one.
    private(set) var revision = 0

    /// The current definitions with their revision, in one read.
    var snapshot: DefinitionsSnapshot {
        DefinitionsSnapshot(revision: revision, definitions: definitions)
    }

    private var storage: any DefinitionStorage

    /// The current definitions as they would be without any pick: what the last load gave, with every plan
    /// that a caller applied since. Taking the picks back makes them current.
    private var unpicked: Definitions

    /// The fingerprint of the definitions that the storage holds, which the record of picks states. It is
    /// `nil` when those definitions cannot be written as a document, and nothing is remembered then.
    private var fingerprint: String?

    /// Creates a store with the definitions of the given storage, with their default plan applied, and with
    /// the picks of that storage applied after it.
    ///
    /// The default plan is the plan that the settings of the definitions designate. Definitions without one
    /// are current as the storage gives them, but for the picks. Nothing is saved, so the storage holds what
    /// it held before.
    ///
    /// The picks count only when they were made for the definitions that the storage holds. A record of
    /// picks that was made for other definitions, or that cannot be read, never keeps a store from starting:
    /// the store starts without picks, and the record stays as it is until a pick, an import, or
    /// ``resetPicks()`` replaces or removes it.
    ///
    /// - Parameter storage: Where the store keeps the definitions that it imports and the picks that are
    ///   made. By default, the store keeps them in memory, and they are gone when the process ends.
    /// - Throws: A ``StorageFailure`` when the storage cannot give its definitions.
    public init(storage: any DefinitionStorage = InMemoryDefinitionStorage()) throws(StorageFailure) {
        let stored = try storage.load()
        let loaded = stored.applyingDefaultPlan().definitions
        let fingerprint = try? stored.fingerprint()
        let picks = Self.picks(of: storage, madeFor: fingerprint)
        self.definitions = loaded.applying(picks)
        self.unpicked = loaded
        self.picks = picks
        self.fingerprint = fingerprint
        self.storage = storage
    }

    /// Returns the picks of the record that the storage holds, or no picks when the storage holds no record
    /// that was made for the definitions with the fingerprint. A record that cannot be loaded or read gives
    /// no picks either.
    private static func picks(of storage: any DefinitionStorage, madeFor fingerprint: String?) -> Picks {
        guard
            let fingerprint,
            let data = try? storage.loadPickRecord(),
            let record = PickRecord(data: data),
            record.fingerprint == fingerprint
        else {
            return .empty
        }
        return record.picks
    }

    /// Puts the definitions of a definitions document, with their default plan applied, in the place of all
    /// current definitions, and drops all picks.
    ///
    /// Nothing of the definitions from before remains, and every definition of the document keeps its
    /// identifier. The storage is given the definitions as the document states them, and the import reports
    /// success only after the storage holds them and no pick counts anymore. The default plan of the document
    /// is applied afterwards, to the current definitions only. A document without a default plan gives the
    /// definitions that it states.
    ///
    /// The picks were made for the definitions from before, so the import drops them, also when the document
    /// is the one that was imported before.
    ///
    /// The storage can still hold picks that were made for the document at an earlier time, before another
    /// document took its place: an import that is cut off, or that cannot remove the record, leaves them
    /// behind. They count for nothing in the meantime, and the import drops them before the storage is given
    /// the definitions, so they never count again.
    ///
    /// - Parameter document: The bytes of the document, which is JSON in UTF-8.
    /// - Returns: The current definitions after the import, which are the definitions of the document with
    ///   their default plan applied.
    /// - Throws: The ``DocumentFault`` of a document that is refused, or a ``StorageFailure`` when the storage
    ///   cannot store the definitions or cannot drop picks that would count for them. Either way, the
    ///   current definitions and the picks are as they were before, and the storage holds the definitions
    ///   that it held.
    @discardableResult
    public func importDocument(_ document: Data) throws -> Definitions {
        let imported = try DefinitionsDocument.definitions(from: document)
        let importedFingerprint = try? imported.fingerprint()
        try removeRecord(leftBehindForDefinitionsWith: importedFingerprint)
        try storage.save(imported)
        try removeRecord(afterSavingDefinitionsWith: importedFingerprint)
        let loaded = imported.applyingDefaultPlan().definitions
        definitions = loaded
        unpicked = loaded
        picks = .empty
        fingerprint = importedFingerprint
        revision += 1
        return definitions
    }

    /// Tells the storage to keep no record of picks, before it is given the definitions with the given
    /// fingerprint, when the record that it holds was made for those definitions and was left behind.
    ///
    /// A record is left behind for definitions that the storage held at an earlier time: by an import that
    /// was cut off after its save, by an import that could not remove the record, or by a document that was
    /// replaced while the app was not running. It counts for nothing while the storage holds other
    /// definitions, and it would count again as soon as the storage holds the ones that it was made for. So
    /// it has to be gone before the save, and nothing has changed when the removal fails.
    ///
    /// The record of the store itself was made for the definitions that the storage holds. It stays until
    /// the imported definitions are saved, because its picks would be lost when that save fails. A record
    /// that the storage cannot give, or that cannot be read, is not known to count, and it is left as a
    /// start leaves it.
    private func removeRecord(leftBehindForDefinitionsWith imported: String?) throws(StorageFailure) {
        guard
            let imported,
            imported != fingerprint,
            let data = try? storage.loadPickRecord(),
            PickRecord(data: data)?.fingerprint == imported
        else {
            return
        }
        try storage.savePickRecord(nil)
    }

    /// Tells the storage to keep no record of picks, after it saved the definitions with the given
    /// fingerprint.
    ///
    /// When the saved definitions are the ones that the storage held before, the record would still count
    /// for them, so the removal has to succeed. Nothing has changed when it fails, because the definitions
    /// are the same. Otherwise the save was the commit: a record for the saved definitions was removed
    /// before the save, so the record that is left states the fingerprint of other definitions and counts no
    /// more, and a failure to remove it is ignored.
    private func removeRecord(afterSavingDefinitionsWith saved: String?) throws(StorageFailure) {
        if let saved, saved == fingerprint {
            try storage.savePickRecord(nil)
        } else {
            try? storage.savePickRecord(nil)
        }
    }

    /// Applies the plan of the current definitions that has the given identifier.
    ///
    /// Each item of the plan puts the service that it names into the state of the item: the service gets the
    /// response mode and the delay of the item, and the scenario that the item names becomes its default
    /// scenario. An item that names no service is skipped. An item that names no scenario of its service
    /// leaves the default scenario of that service as it is. The report says so in both cases. Every service
    /// that the plan does not name stays as it is, also as an earlier plan put it.
    ///
    /// The plan changes the current definitions only, and nothing is saved. The settings that it gives to
    /// services last until another plan or a pick changes them, until a document is imported, or until the
    /// app ends. A plan changes a picked setting as it changes any other. The plan is not remembered, so the
    /// pick counts again at the next launch. To have a plan remembered, pick it with ``pickPlan(_:)``.
    ///
    /// - Parameter id: The identifier of a plan of the current definitions.
    /// - Returns: What applying the plan did: the plan, the items that were skipped, and the scenario names
    ///   that named no scenario.
    /// - Throws: ``PlanNotFound`` when no plan of the current definitions has the identifier. The current
    ///   definitions are as they were before.
    @discardableResult
    public func applyPlan(_ id: PlanID) throws(PlanNotFound) -> PlanApplyReport {
        guard let plan = definitions.plan(id) else {
            throw .identifier(id)
        }
        return apply(plan)
    }

    /// Applies the plan of the current definitions that has the given name, as ``applyPlan(_:)`` applies a
    /// plan.
    ///
    /// The name is compared without regard to letter case and to the whitespace around it. Of several plans
    /// with the name, the one that the definitions list first is applied.
    ///
    /// - Parameter name: The name of a plan of the current definitions.
    /// - Returns: What applying the plan did: the plan, the items that were skipped, and the scenario names
    ///   that named no scenario.
    /// - Throws: ``PlanNotFound`` when no plan of the current definitions has the name. The current
    ///   definitions are as they were before.
    @discardableResult
    public func applyPlan(named name: String) throws(PlanNotFound) -> PlanApplyReport {
        guard let plan = definitions.plan(named: name) else {
            throw .name(name)
        }
        return apply(plan)
    }

    /// Makes the current definitions with the plan applied current, and returns the report of that. The
    /// definitions without picks get the plan as well, so that taking the picks back leaves what the plan
    /// gave.
    private func apply(_ plan: Plan) -> PlanApplyReport {
        let applied = definitions.applying(plan)
        definitions = applied.definitions
        unpicked = unpicked.applying(plan).definitions
        revision += 1
        return applied.report
    }

    /// Picks a scenario of a service as the default scenario of that service.
    ///
    /// The service gets the scenario as its default scenario, which answers in static mode, and it keeps
    /// every other setting. The pick is remembered: the storage holds it before it takes effect, and it
    /// counts again at the next launch, in the place of the default scenario that the document and its
    /// default plan give. It lasts until another pick names a default scenario for the service, until
    /// ``resetPicks()``, or until a document is imported.
    ///
    /// - Parameters:
    ///   - scenario: The identifier of a scenario of the service.
    ///   - service: The identifier of a service of the current definitions. Of several services with the
    ///     identifier, the one that the definitions list first is picked for.
    /// - Returns: The service as it is after the pick.
    /// - Throws: ``ServiceNotFound`` when no service of the current definitions has the identifier,
    ///   ``ScenarioNotFound`` when the service has no scenario with the identifier, or a
    ///   ``StorageFailure`` when the storage cannot store the pick. Either way, the current definitions
    ///   and the picks are as they were before.
    @discardableResult
    public func pickDefaultScenario(_ scenario: ScenarioID, for service: ServiceID) throws -> Service {
        let found = try self.service(service)
        guard found.hasScenario(scenario) else {
            throw ScenarioNotFound(id: scenario, serviceID: service)
        }
        return try pick(PickedSettings(defaultScenarioID: scenario), for: found)
    }

    /// Picks a response mode for a service.
    ///
    /// The service gets the response mode, and it keeps every other setting. The pick is remembered as
    /// ``pickDefaultScenario(_:for:)`` describes it, and it lasts until another pick names a response mode
    /// for the service, until ``resetPicks()``, or until a document is imported.
    ///
    /// - Parameters:
    ///   - responseMode: How the service answers a request.
    ///   - service: The identifier of a service of the current definitions. Of several services with the
    ///     identifier, the one that the definitions list first is picked for.
    /// - Returns: The service as it is after the pick.
    /// - Throws: ``ServiceNotFound`` when no service of the current definitions has the identifier, or a
    ///   ``StorageFailure`` when the storage cannot store the pick. Either way, the current definitions
    ///   and the picks are as they were before.
    @discardableResult
    public func pickResponseMode(_ responseMode: ResponseMode, for service: ServiceID) throws -> Service {
        try pick(PickedSettings(responseMode: responseMode), for: self.service(service))
    }

    /// Picks a delay for a service.
    ///
    /// The service gets the delay, and it keeps every other setting. A delay that is not greater than 0 is
    /// no delay. The pick is remembered as ``pickDefaultScenario(_:for:)`` describes it, and it lasts until
    /// another pick names a delay for the service, until ``resetPicks()``, or until a document is imported.
    ///
    /// - Parameters:
    ///   - milliseconds: The delay of a response in milliseconds.
    ///   - service: The identifier of a service of the current definitions. Of several services with the
    ///     identifier, the one that the definitions list first is picked for.
    /// - Returns: The service as it is after the pick.
    /// - Throws: ``ServiceNotFound`` when no service of the current definitions has the identifier, or a
    ///   ``StorageFailure`` when the storage cannot store the pick. Either way, the current definitions
    ///   and the picks are as they were before.
    @discardableResult
    public func pickDelay(milliseconds: Int, for service: ServiceID) throws -> Service {
        try pick(PickedSettings(delayMillis: milliseconds), for: self.service(service))
    }

    /// Picks the plan of the current definitions that has the given identifier.
    ///
    /// Picking a plan changes the current definitions as ``applyPlan(_:)`` does, and it gives the same
    /// report. What differs is that the settings of the plan are remembered as picks: for every service that
    /// an item names, the response mode and the delay of the item, and the default scenario when the item
    /// names a scenario of that service. An item that is skipped picks nothing, and an item that names no
    /// scenario of its service leaves an earlier pick of the default scenario of that service as it is.
    ///
    /// The picks last as those of single settings do: until another pick changes the same setting of the
    /// same service, until ``resetPicks()``, or until a document is imported.
    ///
    /// - Parameter id: The identifier of a plan of the current definitions.
    /// - Returns: What applying the plan did: the plan, the items that were skipped, and the scenario names
    ///   that named no scenario.
    /// - Throws: ``PlanNotFound`` when no plan of the current definitions has the identifier, or a
    ///   ``StorageFailure`` when the storage cannot store the picks. Either way, the current definitions
    ///   and the picks are as they were before.
    @discardableResult
    public func pickPlan(_ id: PlanID) throws -> PlanApplyReport {
        guard let plan = definitions.plan(id) else {
            throw PlanNotFound.identifier(id)
        }
        return try pick(plan)
    }

    /// Picks the plan of the current definitions that has the given name, as ``pickPlan(_:)`` picks a plan.
    ///
    /// The name is compared without regard to letter case and to the whitespace around it. Of several plans
    /// with the name, the one that the definitions list first is picked.
    ///
    /// - Parameter name: The name of a plan of the current definitions.
    /// - Returns: What applying the plan did: the plan, the items that were skipped, and the scenario names
    ///   that named no scenario.
    /// - Throws: ``PlanNotFound`` when no plan of the current definitions has the name, or a
    ///   ``StorageFailure`` when the storage cannot store the picks. Either way, the current definitions
    ///   and the picks are as they were before.
    @discardableResult
    public func pickPlan(named name: String) throws -> PlanApplyReport {
        guard let plan = definitions.plan(named: name) else {
            throw PlanNotFound.name(name)
        }
        return try pick(plan)
    }

    /// Takes all picks back.
    ///
    /// No pick counts after that: every service has the settings that it would have if nothing had been
    /// picked since the definitions were loaded. What a plan gave to a service since then stays, whether the
    /// plan was applied before a pick or after it. The storage keeps no record anymore, so the picks are
    /// gone for every later launch as well.
    ///
    /// This is the operation for a Reset action. It takes back the picks only: for a store to which no plan
    /// was applied, it leads back to the definitions of the last load.
    ///
    /// - Returns: The current definitions after the picks were taken back.
    /// - Throws: A ``StorageFailure`` when the storage cannot remove the record. The current definitions
    ///   and the picks are as they were before.
    @discardableResult
    public func resetPicks() throws(StorageFailure) -> Definitions {
        try storage.savePickRecord(nil)
        picks = .empty
        definitions = unpicked
        revision += 1
        return definitions
    }

    /// Returns the service of the current definitions that has the identifier, which is the first of several
    /// with it.
    private func service(_ id: ServiceID) throws(ServiceNotFound) -> Service {
        guard let service = definitions.service(id) else {
            throw ServiceNotFound(id: id)
        }
        return service
    }

    /// Makes the settings a pick for the service: gives the storage the picks with them first, and gives the
    /// service the settings afterwards. Only the picked settings change in the current definitions, so what
    /// a plan gave to the service since an earlier pick stays.
    private func pick(_ settings: PickedSettings, for service: Service) throws(StorageFailure) -> Service {
        var picked = picks
        picked.add(settings, for: service.id)
        var single = Picks()
        single.add(settings, for: service.id)
        try save(picked)
        picks = picked
        definitions = definitions.applying(single)
        revision += 1
        return service.with(settings)
    }

    /// Makes the settings that the plan gives to services picks: gives the storage the picks with them first,
    /// and makes the current definitions with the plan applied current afterwards.
    private func pick(_ plan: Plan) throws(StorageFailure) -> PlanApplyReport {
        let applied = definitions.applied(plan)
        var picked = picks
        picked.add(applied.given)
        try save(picked)
        picks = picked
        definitions = applied.definitions
        revision += 1
        return applied.report
    }

    /// Gives the storage the record of the picks, or tells it to keep none when nothing is picked.
    private func save(_ picks: Picks) throws(StorageFailure) {
        guard picks.isEmpty == false else {
            try storage.savePickRecord(nil)
            return
        }
        guard let fingerprint else {
            throw StorageFailure("The picks cannot be remembered, because the definitions cannot be written as a document.")
        }
        let record: Data
        do {
            record = try PickRecord(fingerprint: fingerprint, picks: picks).data()
        } catch {
            throw StorageFailure("The picks cannot be remembered. \(error.localizedDescription)")
        }
        try storage.savePickRecord(record)
    }
}

/// The definitions of a store at one moment, with the number of changes that had taken effect by then.
struct DefinitionsSnapshot: Sendable {
    /// How many imports, plans, and picks had taken effect.
    let revision: Int

    /// The definitions that were current.
    let definitions: Definitions
}
