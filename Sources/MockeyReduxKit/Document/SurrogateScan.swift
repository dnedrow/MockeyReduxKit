import Foundation

/// Looks for half of a surrogate pair among the escapes in the strings of a JSON text.
///
/// JSON can state one half of a surrogate pair as an escape, such as `\ud83d`. A JVM string holds such a half,
/// and a Swift `String` cannot. Foundation refuses the escape as a text that is not JSON, so this scan looks
/// for it first, and the reader can say what is really wrong.
struct SurrogateScan {
    private let bytes: [UInt8]
    private var index = 0

    private init(_ json: Data) {
        bytes = [UInt8](json)
    }

    /// Returns whether a string of the JSON text holds an escape for half of a surrogate pair.
    static func findsHalfOfAPair(in json: Data) -> Bool {
        var scan = SurrogateScan(json)
        return scan.findsHalfOfAPair()
    }

    private mutating func findsHalfOfAPair() -> Bool {
        var isInString = false
        while index < bytes.count {
            let byte = bytes[index]
            if isInString, byte == Self.backslash {
                if stepsOverHalfOfAPair() {
                    return true
                }
            } else {
                if byte == Self.quote {
                    isInString.toggle()
                }
                index += 1
            }
        }
        return false
    }

    /// Steps over the escape at the index, and returns whether it is half of a surrogate pair.
    private mutating func stepsOverHalfOfAPair() -> Bool {
        guard let unit = codeUnit(at: index) else {
            index += Self.shortEscapeLength
            return false
        }
        index += Self.unicodeEscapeLength
        if Self.highSurrogates.contains(unit) {
            guard let next = codeUnit(at: index), Self.lowSurrogates.contains(next) else {
                return true
            }
            index += Self.unicodeEscapeLength
            return false
        }
        return Self.lowSurrogates.contains(unit)
    }

    /// Returns the UTF-16 code unit of the escape `\uXXXX` at the position, or `nil` when there is no such
    /// escape.
    private func codeUnit(at position: Int) -> UInt16? {
        guard position + Self.unicodeEscapeLength <= bytes.count,
              bytes[position] == Self.backslash,
              bytes[position + 1] == Self.lowerU
        else {
            return nil
        }
        var unit: UInt16 = 0
        for byte in bytes[(position + 2)..<(position + Self.unicodeEscapeLength)] {
            guard let digit = Character(UnicodeScalar(byte)).hexDigitValue else {
                return nil
            }
            unit = unit << 4 | UInt16(digit)
        }
        return unit
    }

    private static let quote = UInt8(ascii: "\"")
    private static let backslash = UInt8(ascii: "\\")
    private static let lowerU = UInt8(ascii: "u")
    private static let shortEscapeLength = 2
    private static let unicodeEscapeLength = 6
    private static let highSurrogates: ClosedRange<UInt16> = 0xD800...0xDBFF
    private static let lowSurrogates: ClosedRange<UInt16> = 0xDC00...0xDFFF
}
