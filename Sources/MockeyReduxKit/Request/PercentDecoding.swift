extension String {
    /// The text with every percent escape replaced by the character that it stands for in UTF-8.
    ///
    /// A `%` that starts no escape stays as it is, and so does a `+`: it stands for a space in form data
    /// only. Bytes that are no UTF-8 become the replacement character.
    var percentDecoded: String {
        decoded(plusIsSpace: false)
    }

    /// The text decoded as form data is: a `+` stands for a space, and a percent escape for a byte of UTF-8
    /// text.
    ///
    /// A `%` that starts no escape stays as it is, and a `+` that an escape stands for stays a `+`.
    var formDecoded: String {
        decoded(plusIsSpace: true)
    }

    /// Returns the text without its percent escapes, and without its plus signs when they stand for spaces.
    private func decoded(plusIsSpace: Bool) -> String {
        let bytes = Array(utf8)
        guard bytes.contains(Self.percent) || (plusIsSpace && bytes.contains(Self.plus)) else {
            return self
        }
        var decoded = [UInt8]()
        decoded.reserveCapacity(bytes.count)
        var index = 0
        while index < bytes.count {
            if let byte = Self.escapedByte(in: bytes, at: index) {
                decoded.append(byte)
                index += Self.escapeLength
            } else {
                decoded.append(plusIsSpace && bytes[index] == Self.plus ? Self.space : bytes[index])
                index += 1
            }
        }
        return String(lossyUTF8: decoded)
    }

    /// Returns the byte that the escape at the index stands for, or `nil` when no escape starts there.
    private static func escapedByte(in bytes: [UInt8], at index: Int) -> UInt8? {
        guard bytes[index] == percent, index + escapeLength <= bytes.count,
              let high = hexValue(of: bytes[index + 1]),
              let low = hexValue(of: bytes[index + 2])
        else {
            return nil
        }
        return high << 4 | low
    }

    /// Returns the value of the hexadecimal digit of ASCII that the byte is, or `nil` when it is none.
    private static func hexValue(of byte: UInt8) -> UInt8? {
        switch byte {
        case UInt8(ascii: "0")...UInt8(ascii: "9"):
            byte - UInt8(ascii: "0")
        case UInt8(ascii: "a")...UInt8(ascii: "f"):
            byte - UInt8(ascii: "a") + 10
        case UInt8(ascii: "A")...UInt8(ascii: "F"):
            byte - UInt8(ascii: "A") + 10
        default:
            nil
        }
    }

    private static let percent = UInt8(ascii: "%")
    private static let plus = UInt8(ascii: "+")
    private static let space = UInt8(ascii: " ")
    private static let escapeLength = 3
}
