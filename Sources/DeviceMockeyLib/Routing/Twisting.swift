import Foundation

extension Definitions {
    /// The twist configuration that is enabled, or `nil` when twisting is off: when the settings enable none,
    /// or one that the definitions do not hold.
    var enabledTwist: TwistConfiguration? {
        settings.enabledTwistID.flatMap { enabled in
            twists.first { $0.id == enabled }
        }
    }

    /// Returns the text of the target that a request is handled as: the given text as the enabled twist
    /// configuration rewrites it, or the text itself when no configuration is enabled or no pair of it
    /// applies. Services are looked up for the twisted target, and a request that is forwarded goes to it.
    func twisted(_ target: String) -> String {
        enabledTwist?.twisted(target) ?? target
    }
}

extension TwistConfiguration {
    /// Returns the text of a target as this configuration rewrites it.
    ///
    /// The first pair applies whose origination text occurs in the target: every occurrence of that text is
    /// replaced with the destination text of the pair. No other pair applies after that, also not one whose
    /// origination text occurs in the result. Both texts are taken as they are written, letter for letter
    /// and in their letter case. A pair without an origination text never applies.
    func twisted(_ target: String) -> String {
        let applies = pairs.first { $0.origination.isEmpty == false && target.holds($0.origination) }
        guard let applies else {
            return target
        }
        return target.replacingOccurrences(of: applies.origination, with: applies.destination, options: .literal)
    }
}
