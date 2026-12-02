import Foundation

/// Tells that a service has no scenario with the identifier that a pick names as its default scenario.
///
/// Only a scenario of a service can become the default scenario of that service, so a scenario of another
/// service is not found either. The current definitions and the picks stay as they are when a scenario is
/// not found.
public struct ScenarioNotFound: Error, Hashable, Sendable {
    /// The identifier that no scenario of the service has.
    public let id: ScenarioID

    /// The identifier of the service that has no such scenario.
    public let serviceID: ServiceID

    /// Creates the error for an identifier that no scenario of a service has.
    ///
    /// - Parameters:
    ///   - id: The identifier that no scenario of the service has.
    ///   - serviceID: The identifier of the service that has no such scenario.
    public init(id: ScenarioID, serviceID: ServiceID) {
        self.id = id
        self.serviceID = serviceID
    }
}

extension ScenarioNotFound: CustomStringConvertible, LocalizedError {
    /// A sentence that states the identifier that no scenario of the service has.
    public var description: String {
        "The service has no scenario with the identifier \(id.rawValue)."
    }

    /// A sentence that states the identifier that no scenario of the service has.
    public var errorDescription: String? {
        description
    }
}
