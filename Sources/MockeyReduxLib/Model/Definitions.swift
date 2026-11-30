/// Everything that is defined: the services with their scenarios, the plans, the twist configurations, and
/// the settings.
///
/// A value never changes. Whoever holds one can read it from any thread.
public struct Definitions: Hashable, Sendable {
    /// The services, in the order in which they were created.
    public let services: [Service]

    /// The plans.
    public let plans: [Plan]

    /// The twist configurations.
    public let twists: [TwistConfiguration]

    /// The settings.
    public let settings: Settings

    /// Definitions without services, plans, twist configurations, and settings.
    public static let empty = Definitions()

    /// Creates definitions.
    ///
    /// - Parameters:
    ///   - services: The services, in the order in which they were created.
    ///   - plans: The plans.
    ///   - twists: The twist configurations.
    ///   - settings: The settings.
    public init(
        services: [Service] = [],
        plans: [Plan] = [],
        twists: [TwistConfiguration] = [],
        settings: Settings = Settings()
    ) {
        self.services = services
        self.plans = plans
        self.twists = twists
        self.settings = settings
    }
}
