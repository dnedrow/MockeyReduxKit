@testable import DeviceMockeyLib
import Testing

/// How text is compared and taken apart: code unit by code unit, as Mockey Redux does it.
struct TextTests {
    @Test func bytesThatAreUTF8AreTheirText() {
        #expect(String(lossyUTF8: [0x63, 0x61, 0x66, 0xC3, 0xA9]) == "café")
        #expect(String(lossyUTF8: [UInt8]()).isEmpty)
    }

    @Test func eachSequenceOfBytesThatIsNoUTF8BecomesOneReplacementCharacter() {
        #expect(String(lossyUTF8: [0x61, 0xFF, 0x62]) == "a\u{FFFD}b")
        #expect(String(lossyUTF8: [0x63, 0x61, 0x66, 0xE9]) == "caf\u{FFFD}")
        #expect(String(lossyUTF8: [0xE2, 0x82, 0x61]) == "\u{FFFD}a")
        #expect(String(lossyUTF8: [0xFF, 0xFE]) == "\u{FFFD}\u{FFFD}")
    }

    @Test func aTextHoldsAnotherCodeUnitByCodeUnit() {
        #expect("ticker=goog".holds("goog"))
        #expect("ticker=goog".holds("GOOG") == false)
        #expect("e\u{301}".holds("e"))
        #expect("\u{E9}".holds("e\u{301}") == false)
        #expect("a.b".holds("."))
    }

    @Test func everyTextHoldsTheEmptyText() {
        #expect("home".holds(""))
        #expect("".holds(""))
        #expect("".holds("a") == false)
    }

    @Test func textsAreTheSameWithoutRegardToLetterCase() {
        #expect("X-HTTP-Method-Override".equalsIgnoringCase("x-http-method-override"))
        #expect("charset".equalsIgnoringCase("CHARSET"))
        #expect("charset".equalsIgnoringCase("charsets") == false)
        #expect("".equalsIgnoringCase(""))
    }

    @Test func spacesAndControlCharactersAroundATextAreTrimmed() {
        #expect("  gold \n".trimmingSpaceAndControl == "gold")
        #expect("\t a b \r\n".trimmingSpaceAndControl == "a b")
        #expect("gold".trimmingSpaceAndControl == "gold")
        #expect(" \n\t".trimmingSpaceAndControl.isEmpty)
        #expect("\u{A0}gold\u{A0}".trimmingSpaceAndControl == "\u{A0}gold\u{A0}")
    }

    @Test func aTextOfSpacesAndControlCharactersHoldsNothingElse() {
        #expect("  \n".isSpaceAndControlOnly)
        #expect("".isSpaceAndControlOnly)
        #expect(" a ".isSpaceAndControlOnly == false)
        #expect("\u{A0}".isSpaceAndControlOnly == false)
    }

    @Test func aTextIsDividedIntoItsPartsWithTheEmptyOnes() {
        #expect("a=1&&b=2&".parts(separatedBy: "&") == ["a=1", "", "b=2", ""])
        #expect("customer".parts(separatedBy: "/") == ["customer"])
        #expect("".parts(separatedBy: "/") == [""])
        #expect("/".parts(separatedBy: "/") == ["", ""])
    }

    @Test func aSeparatorBeforeACombiningCharacterIsStillASeparator() {
        #expect("a/\u{301}b".parts(separatedBy: "/") == ["a", "\u{301}b"])
        #expect("a=\u{301}b".divided(atFirst: "=").after == "\u{301}b")
    }

    @Test func aTextIsDividedAtTheFirstSeparator() {
        #expect("a=b=c".divided(atFirst: "=").before == "a")
        #expect("a=b=c".divided(atFirst: "=").after == "b=c")
        #expect("debug".divided(atFirst: "=").before == "debug")
        #expect("debug".divided(atFirst: "=").after == nil)
        #expect("debug=".divided(atFirst: "=").after == "")
    }
}
