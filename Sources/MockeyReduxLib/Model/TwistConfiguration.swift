/// A named list of replacements for request targets.
///
/// Of its pairs, the first that applies to a target is used.
public struct TwistConfiguration: Hashable, Sendable {
    /// The identifier of the twist configuration.
    public let id: TwistID

    /// The name of the twist configuration.
    public let name: String

    /// The replacements, in the order in which they are tried.
    public let pairs: [TwistPair]

    /// Creates a twist configuration.
    ///
    /// - Parameters:
    ///   - id: The identifier of the twist configuration.
    ///   - name: The name of the twist configuration.
    ///   - pairs: The replacements, in the order in which they are tried.
    public init(id: TwistID, name: String, pairs: [TwistPair] = []) {
        self.id = id
        self.name = name
        self.pairs = pairs
    }
}

/// One replacement: a target that contains `origination` gets `destination` in its place.
public struct TwistPair: Hashable, Sendable {
    /// The text that is replaced.
    public let origination: String

    /// The text that takes its place.
    public let destination: String

    /// Creates a replacement.
    ///
    /// - Parameters:
    ///   - origination: The text that is replaced.
    ///   - destination: The text that takes its place.
    public init(origination: String, destination: String) {
        self.origination = origination
        self.destination = destination
    }
}
