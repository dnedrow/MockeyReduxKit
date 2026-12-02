@testable import DeviceMockeyLib
import Testing

/// Percent-decoding and form-decoding, with the cases of `TargetTest` and `MockRequestTest` of Mockey Redux.
struct PercentDecodingTests {
    @Test(arguments: [
        ("customer/%7B123%7D", "customer/{123}"),
        ("a%20b/%C3%A9/%E2%82%AC/%F0%9F%98%80", "a b/é/€/😀"),
        ("a%2Fb", "a/b"),
        ("100%25", "100%"),
        ("a%7bb%7d", "a{b}")
    ])
    func anEscapeStandsForAByteOfUTF8Text(escaped: String, decoded: String) {
        #expect(escaped.percentDecoded == decoded)
    }

    @Test func aDecodedEscapeIsNotDecodedAgain() {
        #expect("a%2520b".percentDecoded == "a%20b")
    }

    @Test(arguments: ["100%", "100%/a", "%4", "%zz/%4g/%%", "%１２"])
    func aPercentSignThatStartsNoEscapeStaysAsItIs(text: String) {
        #expect(text.percentDecoded == text)
        #expect(text.formDecoded == text)
    }

    @Test func anEscapeAfterAPercentSignIsStillAnEscape() {
        #expect("%%2041".percentDecoded == "% 41")
    }

    @Test func aPlusSignStaysAPlusSignOutsideFormData() {
        #expect("a+b".percentDecoded == "a+b")
        #expect("a%2Bb".percentDecoded == "a+b")
        #expect("a+b%20c".percentDecoded == "a+b c")
    }

    @Test func aPlusSignIsASpaceInFormData() {
        #expect("jane+doe".formDecoded == "jane doe")
        #expect("jane%20doe".formDecoded == "jane doe")
        #expect("a+b%".formDecoded == "a b%")
    }

    @Test func aPlusSignThatAnEscapeStandsForStaysAPlusSignInFormData() {
        #expect("a%2Bb".formDecoded == "a+b")
        #expect("1%2B1+2".formDecoded == "1+1 2")
    }

    @Test func bytesThatAreNoUTF8BecomeTheReplacementCharacter() {
        #expect("caf%E9".percentDecoded == "caf\u{FFFD}")
        #expect("a%FFb".percentDecoded == "a\u{FFFD}b")
        #expect("caf%E9".formDecoded == "caf\u{FFFD}")
    }

    @Test func charactersOutsideEscapesStayAsTheyAre() {
        #expect("grüße/日本/😀".percentDecoded == "grüße/日本/😀")
        #expect("".percentDecoded.isEmpty)
    }
}
