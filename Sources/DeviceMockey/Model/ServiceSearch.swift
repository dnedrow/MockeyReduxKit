#if os(iOS)
import Foundation

/// The search of the Services screen: which services match a search text.
///
/// A service matches when its name, its mock URL pattern, one of its real URLs, or one of its tags contains
/// the text. Letter case does not count, and neither does the whitespace around the text. A blank text
/// matches every service.
enum ServiceSearch {
    /// Returns the text that a search looks for: the search text without the whitespace around it, or `nil`
    /// for a blank search text.
    static func term(of text: String) -> String? {
        let term = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty ? nil : term
    }

    /// Returns whether a service matches a search text.
    static func matches(_ row: ServiceRow, _ text: String) -> Bool {
        guard let term = term(of: text) else {
            return true
        }
        return contains(row, term)
    }

    /// Returns the rows of the services that match a search text, in their order.
    static func rows(_ rows: [ServiceRow], matching text: String) -> [ServiceRow] {
        guard let term = term(of: text) else {
            return rows
        }
        return rows.filter { contains($0, term) }
    }

    private static func contains(_ row: ServiceRow, _ term: String) -> Bool {
        holds(row.name, term)
            || holds(row.mockURL, term)
            || row.realURLs.contains { holds($0, term) }
            || row.tags.words.contains { holds($0, term) }
    }

    /// Returns whether the text contains the term, without regard to letter case. The comparison does not
    /// depend on the language of the device.
    private static func holds(_ text: String, _ term: String) -> Bool {
        text.range(of: term, options: .caseInsensitive) != nil
    }
}
#endif
