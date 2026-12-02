import DeviceMockeyLib
import Testing

/// The scenarios of the requirement "Half of a surrogate pair is refused".
struct SurrogatePairTests {
    static let textsWithHalfOfAPair = [
        #"\ud83d"#,
        #"\ude00"#,
        #"\uD83D"#,
        #"\ud83dx"#,
        #"\ud83d\u0041"#,
        #"\ud83d\ud83d\ude00"#,
        #"\ud83d\ude00\ude00"#,
        #"a\"\ud83d"#,
        #"\\\ud83d"#
    ]

    static let textsWithoutHalfOfAPair: [(String, String)] = [
        (#"\ud83d\ude00"#, "\u{1F600}"),
        (#"\uD83D\uDE00"#, "\u{1F600}"),
        (#"\\ud83d"#, #"\ud83d"#),
        (#"{\"a\":\"\\ud83d\"}"#, #"{"a":"\ud83d"}"#),
        (#"\u00e9\n\"\u0041"#, "\u{E9}\n\"A")
    ]

    @Test func aResponseBodyWithHalfOfASurrogatePairRefusesTheDocument() throws {
        let fault = try refusal(of: Document.withScenarioMembers(#""responseBody": "\ud83d""#))

        #expect(fault == .halfSurrogatePair)
        #expect(fault.description.contains("half of a surrogate pair"))
    }

    @Test func aCompleteSurrogatePairIsReadAsTheCharacterThatItStandsFor() throws {
        let read = try definitions(of: Document.withScenarioMembers(#""responseBody": "\ud83d\ude00""#))

        #expect(try read.onlyScenario.responseBody == "\u{1F600}")
        #expect(try read.onlyScenario.responseBody.unicodeScalars.count == 1)
    }

    @Test(arguments: textsWithHalfOfAPair)
    func halfOfASurrogatePairAnywhereInATextRefusesTheDocument(text: String) throws {
        let fault = try refusal(of: Document.withScenarioMembers(#""responseBody": "\#(text)""#))

        #expect(fault == .halfSurrogatePair)
    }

    @Test func halfOfASurrogatePairInTheNameOfAMemberRefusesTheDocument() throws {
        #expect(try refusal(of: #"{"\ud83d": []}"#) == .halfSurrogatePair)
    }

    @Test(arguments: textsWithoutHalfOfAPair)
    func aTextWithoutHalfOfAPairIsRead(text: String, body: String) throws {
        let read = try definitions(of: Document.withScenarioMembers(#""responseBody": "\#(text)""#))

        #expect(try read.onlyScenario.responseBody == body)
    }
}
