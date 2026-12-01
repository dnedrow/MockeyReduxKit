import Foundation

/// Tells that no service of the current definitions has the identifier that a pick names.
///
/// Only a service of the current definitions can be picked for, so a service of definitions that an import
/// replaced is not found either. The current definitions and the picks stay as they are when a service is
/// not found.
public struct ServiceNotFound: Error, Hashable, Sendable {
    /// The identifier that no service has.
    public let id: ServiceID

    /// Creates the error for an identifier that no service has.
    ///
    /// - Parameter id: The identifier that no service has.
    public init(id: ServiceID) {
        self.id = id
    }
}

extension ServiceNotFound: CustomStringConvertible, LocalizedError {
    /// A sentence that states the identifier that no service has.
    public var description: String {
        "No service has the identifier \(id.rawValue)."
    }

    /// A sentence that states the identifier that no service has.
    public var errorDescription: String? {
        description
    }
}
