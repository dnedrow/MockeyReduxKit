import Foundation

/// Holds the current definitions, and keeps the definitions of the last import in a storage.
///
/// A store starts with the definitions of its storage, and an import puts the definitions of a document in
/// the place of all current definitions. Both are a load, and a load applies the default plan of what it
/// loads. A caller applies another plan of the current definitions with ``applyPlan(_:)`` or
/// ``applyPlan(named:)``.
///
/// A plan changes the current definitions only: the storage holds the definitions as they were imported, and
/// nothing of a plan is saved. Every launch of an app therefore starts from the default plan.
///
/// An import saves the definitions of its document first and makes them current afterwards. Imports and
/// plans take effect one after the other.
public actor DefinitionStore {
    /// The current definitions.
    ///
    /// A value that was read does not change: an import and a plan give the store a new value.
    public private(set) var definitions: Definitions

    /// How many changes took effect: every import, and every plan that a caller applied. Whoever compiles
    /// something from the definitions keeps it for one revision, and compiles again for the next one.
    private(set) var revision = 0

    /// The current definitions with their revision, in one read.
    var snapshot: DefinitionsSnapshot {
        DefinitionsSnapshot(revision: revision, definitions: definitions)
    }

    private var storage: any DefinitionStorage

    /// Creates a store with the definitions of the given storage, with their default plan applied.
    ///
    /// The default plan is the plan that the settings of the definitions designate. Definitions without one
    /// are current as the storage gives them. Nothing is saved, so the storage holds what it held before.
    ///
    /// - Parameter storage: Where the store keeps the definitions that it imports. Without one, the store
    ///   keeps them in memory, and they are gone when the process ends.
    /// - Throws: A ``StorageFailure`` when the storage cannot give its definitions.
    public init(storage: any DefinitionStorage = InMemoryDefinitionStorage()) throws(StorageFailure) {
        self.definitions = try storage.load().applyingDefaultPlan().definitions
        self.storage = storage
    }

    /// Puts the definitions of a definitions document, with their default plan applied, in the place of all
    /// current definitions.
    ///
    /// Nothing of the definitions from before remains, and every definition of the document keeps its
    /// identifier. The storage is given the definitions as the document states them, and the import reports
    /// success only after the storage holds them. The default plan of the document is applied afterwards, to
    /// the current definitions only. A document without a default plan gives the definitions that it states.
    ///
    /// - Parameter document: The bytes of the document, which is JSON in UTF-8.
    /// - Returns: The current definitions after the import, which are the definitions of the document with
    ///   their default plan applied.
    /// - Throws: The ``DocumentFault`` of a document that is refused, or the ``StorageFailure`` of a storage
    ///   that cannot store the definitions. Either way, the current definitions and what the storage holds
    ///   are as they were before.
    @discardableResult
    public func importDocument(_ document: Data) throws -> Definitions {
        let imported = try DefinitionsDocument.definitions(from: document)
        try storage.save(imported)
        definitions = imported.applyingDefaultPlan().definitions
        revision += 1
        return definitions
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
    /// services last until another plan changes them, until a document is imported, or until the app ends.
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

    /// Makes the current definitions with the plan applied current, and returns the report of that.
    private func apply(_ plan: Plan) -> PlanApplyReport {
        let applied = definitions.applying(plan)
        definitions = applied.definitions
        revision += 1
        return applied.report
    }
}

/// The definitions of a store at one moment, with the number of changes that had taken effect by then.
struct DefinitionsSnapshot: Sendable {
    /// How many imports and plans had taken effect.
    let revision: Int

    /// The definitions that were current.
    let definitions: Definitions
}
