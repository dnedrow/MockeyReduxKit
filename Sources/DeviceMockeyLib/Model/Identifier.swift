/// The identifier of a definition: an opaque text that is not blank.
///
/// A definition gets its identifier once and keeps it: a definition that is renamed has the same identifier
/// as before. `Definition` is the kind of definition that the identifier belongs to, so the identifier of a
/// service cannot stand where the identifier of a scenario is expected.
public struct Identifier<Definition>: RawRepresentable, Hashable, Sendable {
    /// The text of the identifier.
    public let rawValue: String

    /// Creates an identifier with the given text, or returns `nil` when the text is blank.
    ///
    /// - Parameter rawValue: The text of the identifier.
    public init?(rawValue: String) {
        guard rawValue.isBlank == false else { return nil }
        self.rawValue = rawValue
    }
}

/// The identifier of a ``Service``.
public typealias ServiceID = Identifier<Service>

/// The identifier of a ``Scenario``.
public typealias ScenarioID = Identifier<Scenario>

/// The identifier of a ``Plan``.
public typealias PlanID = Identifier<Plan>

/// The identifier of a ``TwistConfiguration``.
public typealias TwistID = Identifier<TwistConfiguration>
