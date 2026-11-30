/// A URL pattern in the form in which targets are matched against it. A URL pattern is the mock URL of a
/// service or one of its real URLs.
///
/// A variable in a pattern is a name in braces, such as `{id}` in `customer/{id}`. The name is one or more
/// characters other than `/`, `{`, and `}`. Braces that hold no such name are literal text.
///
/// A pattern matches a target only when it matches the whole target. Literal text matches the same text in any
/// letter case, and a variable matches one or more characters other than `/`, so that it never reaches beyond
/// one part of a path. A variable that is followed by literal text in its part of the path ends at the first
/// place where that text occurs. A variable that is followed by another variable takes one character.
///
/// Pattern and target are compared in the form that ``URLText/normalized(_:)`` describes. The literal text of
/// a pattern is percent-decoded as a target is, so that a pattern that is the URL of a real service matches
/// that URL. The variables are found before that, so a brace that an escape stands for is literal text.
struct URLPattern {
    /// A variable of a pattern with the value that a target has for it.
    struct Variable: Hashable {
        /// The name of the variable.
        let name: String

        /// The value, in the letter case of the target and percent-decoded.
        let value: String
    }

    private let segments: [Segment]

    /// The names of the variables, in their order in the pattern.
    let variableNames: [String]

    /// How many characters of the pattern are literal text, counted in the form in which it is compared.
    let literalLength: Int

    /// How many variables the pattern has. Of two patterns that match a target, the one with fewer is more
    /// specific.
    var variableCount: Int {
        variableNames.count
    }

    /// Compiles the pattern. Every text is a pattern: one without a variable matches the targets that equal
    /// it.
    init(_ pattern: String) {
        let scheme = URLText.scheme(of: pattern)
        var parts = Self.parts(of: pattern)
        if let scheme {
            parts = Self.withoutDefaultPort(parts, scheme: scheme)
        }
        let start = scheme.map(URLText.authorityStart) ?? 0
        let segments = Self.segments(of: Self.withoutOuterSlashes(parts, start: start))
        self.segments = segments
        variableNames = segments.flatMap(\.variableNames)
        literalLength = segments.reduce(0) { $0 + $1.literalLength } + segments.count - 1
    }

    /// Returns the value of each variable when the pattern matches the target, and `nil` when it does not.
    ///
    /// The values are in the order of the pattern. A name that the pattern uses more than once has the value
    /// of its first use.
    func match(_ target: Target) -> [Variable]? {
        let texts = target.segments
        guard texts.count == segments.count else {
            return nil
        }
        var variables = [Variable]()
        for (segment, text) in zip(segments, texts) {
            let matches = segment.matches(text) { name, value in
                if variables.contains(where: { $0.name == name }) == false {
                    variables.append(Variable(name: name, value: String(scalars: value)))
                }
            }
            guard matches else {
                return nil
            }
        }
        return variables
    }
}

extension URLPattern {
    /// Takes the pattern apart into its variables and the literal text between them, which is decoded.
    private static func parts(of pattern: String) -> [Part] {
        let scalars = Array(pattern.unicodeScalars)
        var parts = [Part]()
        var literalStart = 0
        var index = 0
        while index < scalars.count {
            if let close = closingBrace(of: scalars, openedAt: index) {
                parts.append(.decoded(scalars[literalStart..<index]))
                parts.append(.variable(String(scalars: scalars[(index + 1)..<close])))
                literalStart = close + 1
                index = close + 1
            } else {
                index += 1
            }
        }
        parts.append(.decoded(scalars[literalStart...]))
        return withoutEmptyLiterals(parts)
    }

    /// Returns the place of the brace that closes the variable that opens at the place, or `nil` when no
    /// variable opens there. The name of a variable is one or more characters other than `/`, `{`, and `}`.
    private static func closingBrace(of scalars: [Unicode.Scalar], openedAt open: Int) -> Int? {
        guard scalars[open] == "{",
              let stop = scalars[(open + 1)...].firstIndex(where: { $0 == "/" || $0 == "{" || $0 == "}" }),
              scalars[stop] == "}", stop > open + 1
        else {
            return nil
        }
        return stop
    }

    /// Leaves out the port of an absolute pattern when it is the default port of the scheme, as
    /// ``URLText/withoutDefaultPort(_:scheme:)`` does for a URL. A port is found only where it is literal text
    /// that ends the host and port: before the first slash after the scheme, or at the end of a pattern
    /// without such a slash.
    private static func withoutDefaultPort(_ parts: [Part], scheme: String) -> [Part] {
        var from = URLText.authorityStart(of: scheme)
        for (index, part) in parts.enumerated() {
            if case .literal(let text) = part, from <= text.count {
                let slash = text[from...].firstIndex(of: "/")
                if slash != nil || index == parts.count - 1 {
                    let end = slash ?? text.count
                    guard let colon = URLText.defaultPort(in: text[from..<end], scheme: scheme) else {
                        return parts
                    }
                    var changed = parts
                    changed[index] = .literal(Array(text[..<colon] + text[end...]))
                    return withoutEmptyLiterals(changed)
                }
            }
            from = 0
        }
        return parts
    }

    /// Leaves out one slash at the start and one at the end, as ``URLText/withoutOuterSlashes(_:start:)`` does
    /// for a URL.
    private static func withoutOuterSlashes(_ parts: [Part], start: Int) -> [Part] {
        var parts = parts
        if case .literal(let first) = parts.first, first.first == "/" {
            parts[0] = .literal(Array(first.dropFirst()))
        }
        if case .literal(let last) = parts.last, last.last == "/" {
            let keepsScheme = parts.count == 1 && last.count <= start
            if keepsScheme == false {
                parts[parts.count - 1] = .literal(Array(last.dropLast()))
            }
        }
        return withoutEmptyLiterals(parts)
    }

    /// Divides the parts at the slashes of their literal text.
    private static func segments(of parts: [Part]) -> [Segment] {
        var segments = [Segment]()
        var current = [Part]()
        for part in parts {
            switch part {
            case .variable:
                current.append(part)
            case .literal(let text):
                let pieces = text.split(separator: "/", omittingEmptySubsequences: false)
                for (index, piece) in pieces.enumerated() {
                    if index > 0 {
                        segments.append(Segment(parts: current))
                        current = []
                    }
                    if piece.isEmpty == false {
                        current.append(.literal(Array(piece)))
                    }
                }
            }
        }
        return segments + [Segment(parts: current)]
    }

    private static func withoutEmptyLiterals(_ parts: [Part]) -> [Part] {
        parts.filter { $0.isEmptyLiteral == false }
    }
}

/// A piece of a URL pattern.
private enum Part {
    /// Text that a target must have in this place, in any letter case.
    case literal([Unicode.Scalar])

    /// A variable with the given name.
    case variable(String)

    /// Returns the literal text that the piece of a pattern is, with its percent escapes decoded.
    static func decoded(_ text: ArraySlice<Unicode.Scalar>) -> Part {
        .literal(Array(String(scalars: text).percentDecoded.unicodeScalars))
    }

    /// Whether the piece is literal text without a character.
    var isEmptyLiteral: Bool {
        if case .literal(let text) = self {
            text.isEmpty
        } else {
            false
        }
    }
}

/// What a URL pattern holds between two slashes. Two literal parts never follow each other.
private struct Segment {
    let parts: [Part]

    /// The names of the variables of the segment, in their order.
    var variableNames: [String] {
        parts.compactMap { part in
            if case .variable(let name) = part {
                name
            } else {
                nil
            }
        }
    }

    /// How many characters of the segment are literal text, in UTF-16 code units as Mockey Redux counts them.
    var literalLength: Int {
        parts.reduce(0) { length, part in
            if case .literal(let text) = part {
                length + text.reduce(0) { $0 + UTF16.width($1) }
            } else {
                length
            }
        }
    }

    /// Returns whether the segment matches the text, which is what a target holds between two slashes, and
    /// tells `capture` the name and the value of each variable. When the segment does not match, `capture`
    /// can have been told of some variables all the same.
    ///
    /// The text that a literal part at the start and at the end takes is fixed. Between them, each variable
    /// ends as early as it can. That finds a match whenever there is one, and it takes no more time than the
    /// length of the text times the length of the pattern.
    func matches(_ text: [Unicode.Scalar], capture: (String, ArraySlice<Unicode.Scalar>) -> Void) -> Bool {
        var first = 0
        var last = parts.count
        var start = 0
        var end = text.count
        if case .literal(let literal) = parts.first {
            guard text.has(literal, at: 0) else {
                return false
            }
            start = literal.count
            first = 1
        }
        if last > first, case .literal(let literal) = parts[last - 1] {
            guard end - start >= literal.count, text.has(literal, at: end - literal.count) else {
                return false
            }
            end -= literal.count
            last -= 1
        }
        if first == last {
            return start == end
        }
        while first < last {
            guard case .variable(let name) = parts[first] else {
                return false
            }
            let valueEnd: Int
            let nextEnd: Int
            var step = 1
            switch first + 1 < last ? parts[first + 1] : nil {
            case .none:
                valueEnd = end
                nextEnd = end
            case .some(.variable):
                valueEnd = start + 1
                nextEnd = valueEnd
            case .some(.literal(let literal)):
                guard let place = text.firstPlace(of: literal, from: start + 1) else {
                    return false
                }
                valueEnd = place
                nextEnd = place + literal.count
                step = 2
            }
            guard valueEnd > start, nextEnd <= end else {
                return false
            }
            capture(name, text[start..<valueEnd])
            start = nextEnd
            first += step
        }
        return true
    }
}
