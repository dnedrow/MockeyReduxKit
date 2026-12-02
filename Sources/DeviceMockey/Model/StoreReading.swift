#if os(iOS)
import DeviceMockeyLib

/// What the screens read from a definition store in one step: the current definitions, and the picks.
///
/// The two belong together. The picks say which settings of the definitions were picked, so a screen that
/// showed the definitions of one moment with the picks of another could mark the wrong setting.
struct StoreReading: Hashable, Sendable {
    /// The current definitions of the store.
    var definitions: Definitions

    /// The picks of the store.
    var picks: Picks

    /// The reading of a store without definitions and without picks.
    static let empty = StoreReading(definitions: .empty, picks: .empty)
}

extension DefinitionStore {
    /// Returns the current definitions and the picks.
    ///
    /// The function is isolated to the store, so both are read in one step: no import, no plan, and no pick
    /// takes effect between the two.
    func reading() -> StoreReading {
        StoreReading(definitions: definitions, picks: picks)
    }
}
#endif
