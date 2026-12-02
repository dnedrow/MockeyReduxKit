import Foundation

/// The fixture documents of the test bundle, which are copied from the tests of Mockey Redux.
enum Fixture: String, CaseIterable {
    /// A document with every kind of definition and every setting.
    case full
    /// A document with one service, one plan, and an outbound proxy.
    case small
    /// The export of a server without definitions.
    case empty

    /// The bytes of the document.
    var data: Data {
        get throws {
            let url = Bundle.module.url(forResource: rawValue, withExtension: "json", subdirectory: "Fixtures")
            guard let url else { throw MissingFixture(name: rawValue) }
            return try Data(contentsOf: url)
        }
    }
}

/// Tells that the test bundle does not hold a fixture document.
struct MissingFixture: Error {
    let name: String
}
