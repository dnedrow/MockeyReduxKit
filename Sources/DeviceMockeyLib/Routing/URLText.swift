/// Compares URLs as targets and URL patterns are compared, and works with the places in their texts.
enum URLText {
    /// The schemes of absolute URLs, each with its default port.
    private static let defaultPorts: KeyValuePairs = ["http": 80, "https": 443]

    /// Returns the scheme of the URL in lower case when the URL is absolute, and `nil` for any other text.
    ///
    /// A URL is absolute when it begins with `http://` or `https://`, in any letter case.
    static func scheme(of url: String) -> String? {
        let scalars = Array(url.unicodeScalars.prefix(longestStart))
        return defaultPorts.first { scalars.has(Array("\($0.key)://".unicodeScalars), at: 0) }?.key
    }

    /// Returns where the host of an absolute URL with the given scheme begins.
    static func authorityStart(of scheme: String) -> Int {
        scheme.unicodeScalars.count + schemeEnd.count
    }

    /// Returns the URL in the form in which targets and URL patterns are compared.
    ///
    /// - Percent escapes are decoded.
    /// - An absolute URL loses its port when that is the default port of the scheme, so that
    ///   `http://host:80/a` and `http://host/a` are the same.
    /// - One slash at the start and one slash at the end are left out.
    ///
    /// The letter case stays as it is. Whoever compares two normalized URLs disregards it.
    static func normalized(_ url: String) -> String {
        let decoded = Array(url.percentDecoded.unicodeScalars)
        guard let scheme = scheme(of: url) else {
            return String(scalars: withoutOuterSlashes(decoded, start: 0))
        }
        let withoutPort = withoutDefaultPort(decoded, scheme: scheme)
        return String(scalars: withoutOuterSlashes(withoutPort, start: authorityStart(of: scheme)))
    }

    /// Returns the decoded absolute URL without its port when that is the default port of the scheme.
    ///
    /// The port is what follows the last colon of the text between the scheme and the first slash, and an
    /// empty port is the default port.
    static func withoutDefaultPort(_ url: [Unicode.Scalar], scheme: String) -> [Unicode.Scalar] {
        let start = authorityStart(of: scheme)
        guard start <= url.count else {
            return url
        }
        let end = url[start...].firstIndex(of: "/") ?? url.count
        guard let colon = defaultPort(in: url[start..<end], scheme: scheme) else {
            return url
        }
        return Array(url[..<colon] + url[end...])
    }

    /// Returns the place of the colon before the default port of the scheme, when that port stands at the
    /// end of the host and port, and `nil` when it does not.
    static func defaultPort(in hostAndPort: ArraySlice<Unicode.Scalar>, scheme: String) -> Int? {
        guard let colon = hostAndPort.lastIndex(of: ":") else {
            return nil
        }
        let digits = hostAndPort[(colon + 1)...]
        guard digits.allSatisfy({ ("0"..."9").contains($0) }) else {
            return nil
        }
        let isDefault = digits.isEmpty || Int(String(scalars: digits)) == defaultPorts.first { $0.key == scheme }?.value
        return isDefault ? colon : nil
    }

    /// Returns the URL without one slash at its start and without one slash at its end. A slash at the end
    /// counts only when it follows the start, which keeps the slashes after the scheme of an absolute URL.
    static func withoutOuterSlashes(_ url: [Unicode.Scalar], start: Int) -> [Unicode.Scalar] {
        let withoutFirst = url.first == "/" ? Array(url.dropFirst()) : url
        guard withoutFirst.count > start, withoutFirst.last == "/" else {
            return withoutFirst
        }
        return Array(withoutFirst.dropLast())
    }

    /// What follows the scheme of an absolute URL.
    private static let schemeEnd = Array("://".unicodeScalars)

    /// The length of the longest text that an absolute URL can begin with.
    private static let longestStart = "https://".unicodeScalars.count
}

extension String {
    /// Creates the text that the scalars make.
    init(scalars: some Sequence<Unicode.Scalar>) {
        self.init(String.UnicodeScalarView(scalars))
    }
}

extension [Unicode.Scalar] {
    /// Returns whether the text has the other text at the place, in any letter case.
    func has(_ other: [Unicode.Scalar], at place: Int) -> Bool {
        guard place >= 0, place + other.count <= count else {
            return false
        }
        return other.indices.allSatisfy { self[place + $0].equalsIgnoringCase(other[$0]) }
    }

    /// Returns the first place at or after the start where the text has the other text, in any letter case,
    /// or `nil` when there is none.
    func firstPlace(of other: [Unicode.Scalar], from start: Int) -> Int? {
        guard start >= 0, start + other.count <= count else {
            return nil
        }
        return (start...(count - other.count)).first { has(other, at: $0) }
    }
}

extension Unicode.Scalar {
    /// Returns whether the two scalars are the same letter in any letter case.
    func equalsIgnoringCase(_ other: Unicode.Scalar) -> Bool {
        if self == other {
            return true
        }
        if isASCII, other.isASCII {
            return asciiLowercased == other.asciiLowercased
        }
        return properties.uppercaseMapping == other.properties.uppercaseMapping
            || properties.lowercaseMapping == other.properties.lowercaseMapping
    }

    /// The value of the scalar, with a capital letter of ASCII as its small letter.
    private var asciiLowercased: UInt32 {
        ("A"..."Z").contains(self) ? value + 0x20 : value
    }
}
