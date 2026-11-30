import Foundation

/// Tells that no plan of the current definitions has the identifier or the name that was asked for.
///
/// Only a plan of the current definitions can be applied, so a plan of definitions that an import replaced
/// is not found either. The current definitions stay as they are when a plan is not found.
public enum PlanNotFound: Error, Hashable, Sendable {
    /// No plan has the identifier.
    case identifier(PlanID)

    /// No plan has the name, which is stated as it was asked for.
    case name(String)
}

extension PlanNotFound: CustomStringConvertible, LocalizedError {
    /// A sentence that states the identifier or the name that no plan has.
    public var description: String {
        switch self {
        case .identifier(let id):
            "No plan has the identifier \(id.rawValue)."
        case .name(let name):
            "No plan has the name '\(name)'."
        }
    }

    /// A sentence that states the identifier or the name that no plan has.
    public var errorDescription: String? {
        description
    }
}
