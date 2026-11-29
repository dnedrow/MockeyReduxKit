import Foundation

extension Scenario {
    /// Returns the response that the scenario gives: its status code, every one of its headers in their order,
    /// and its body.
    ///
    /// The body is given exactly as it is stored: nothing is added to it, and nothing is taken from it. It is
    /// encoded in the charset of the scenario, and a character that this charset cannot encode becomes `?`.
    /// The headers are those of the scenario and no others.
    func response() -> MockResponse {
        MockResponse(statusCode: statusCode, headers: headers, body: responseBody.encoded(as: responseEncoding))
    }

    /// The charset in which the body of the scenario is sent: the one that the `Content-Type` header of the
    /// scenario declares, and UTF-8 otherwise. That is the case when the scenario has no such header, when
    /// the header declares no charset, and when it declares one that is not known or that cannot encode.
    ///
    /// No other header has a say in the charset. Of several `Content-Type` headers, the first one counts.
    var responseEncoding: String.Encoding {
        let contentType = headers.first { $0.name.equalsIgnoringCase("Content-Type") }?.value
        guard let encoding = ContentType.encoding(of: contentType),
              "a".data(using: encoding, allowLossyConversion: false) != nil
        else {
            return .utf8
        }
        return encoding
    }
}

extension MockResponse {
    /// Returns a response that the engine gives on its own, where no scenario answers: the status code, and
    /// the explanation as plain text in UTF-8.
    static func builtIn(statusCode: Int, explanation: String) -> MockResponse {
        MockResponse(
            statusCode: statusCode,
            headers: [Header(name: "Content-Type", value: "text/plain; charset=utf-8")],
            body: Data(explanation.utf8)
        )
    }
}

extension String {
    /// Returns the bytes of the text in the given charset. A character that the charset cannot encode
    /// becomes `?`.
    ///
    /// The text is encoded as a whole when the charset can encode all of it. Otherwise it is encoded one
    /// scalar at a time, so that exactly the scalars that the charset lacks are replaced. A text in UTF-16 is
    /// written as Mockey Redux writes it: with a byte order mark, and with the high byte first.
    func encoded(as encoding: String.Encoding) -> Data {
        guard isEmpty == false, encoding != .utf8 else {
            return Data(utf8)
        }
        if encoding == .utf16 {
            return Data([0xFE, 0xFF]) + (data(using: .utf16BigEndian) ?? Data())
        }
        if let whole = data(using: encoding, allowLossyConversion: false) {
            return whole
        }
        let replacement = "?".data(using: encoding, allowLossyConversion: false) ?? Data("?".utf8)
        return unicodeScalars.reduce(into: Data()) { bytes, scalar in
            bytes.append(String(scalar).data(using: encoding, allowLossyConversion: false) ?? replacement)
        }
    }
}
