@testable import DeviceMockeyLib
import Testing

/// The scenarios of "The enabled twist configuration" and "URL twisting before lookup" of the specification
/// `request-routing`, and the cases of `TwistingTest` of Mockey Redux.
struct TwistingTests {
    /// Returns the target as a twist configuration with the given pairs rewrites it.
    private func twisted(_ target: String, _ pairs: KeyValuePairs<String, String>) throws -> String {
        try Mock.twist(pairs).twisted(target)
    }

    @Test func withoutAnEnabledTwistConfigurationTheTargetIsUsedAsItIsWritten() throws {
        let definitions = try Definitions(twists: [Mock.twist(["qa1": "qa2"])])

        #expect(definitions.enabledTwist == nil)
        #expect(definitions.twisted("http://qa1.example.com/orders") == "http://qa1.example.com/orders")
        #expect(Definitions.empty.twisted("http://qa1.example.com/orders") == "http://qa1.example.com/orders")
    }

    @Test func anEnabledIdentifierThatNamesNoConfigurationTwistsNothing() throws {
        let definitions = try Definitions(
            twists: [Mock.twist(["qa1": "qa2"])],
            settings: Settings(enabledTwistID: .named("twist-gone"))
        )

        #expect(definitions.enabledTwist == nil)
        #expect(definitions.twisted("http://qa1.example.com/orders") == "http://qa1.example.com/orders")
    }

    @Test func theEnabledTwistConfigurationRewritesTheTarget() throws {
        let toQA2 = try Mock.twist(["qa1": "qa2"], id: "twist-qa2")
        let toQA3 = try Mock.twist(["qa1": "qa3"], id: "twist-qa3")
        let definitions = Definitions(twists: [toQA2, toQA3], settings: Settings(enabledTwistID: toQA3.id))

        #expect(definitions.enabledTwist == toQA3)
        #expect(definitions.twisted("http://qa1.example.com/orders") == "http://qa3.example.com/orders")
    }

    @Test func onlyTheFirstPairThatOccursInTheTargetApplies() throws {
        let twisted = try twisted("http://qa1.example.com/orders", ["qa1": "qa2", "example.com": "example.org"])

        #expect(twisted == "http://qa2.example.com/orders")
    }

    @Test func aLaterPairAppliesWhenNoEarlierOneOccurs() throws {
        let pairs: KeyValuePairs = ["qa1": "qa2", "example.com": "example.org", "orders": "invoices"]

        #expect(try twisted("http://uat1.example.com/orders", pairs) == "http://uat1.example.org/orders")
    }

    @Test func noPairAppliesToTheResultOfAnother() throws {
        #expect(try twisted("a", ["a": "b", "b": "c"]) == "b")
        #expect(try twisted("plain/one", ["a.b": "c", "one": "two", "two": "three"]) == "plain/two")
    }

    @Test func everyOccurrenceOfTheOriginationTextIsReplaced() throws {
        #expect(try twisted("http://qa1.example.com/qa1/orders", ["qa1": "qa2"]) == "http://qa2.example.com/qa2/orders")
        #expect(try twisted("aaaa", ["aa": "ba"]) == "baba")
    }

    @Test func theOriginationTextIsLiteral() throws {
        #expect(try twisted("twist/axb", ["a.b": "c"]) == "twist/axb")
        #expect(try twisted("twist/a.b/axb", ["a.b": "c"]) == "twist/c/axb")
    }

    @Test func charactersThatMeanSomethingInARegularExpressionAreLiteralInBothTexts() throws {
        #expect(try twisted("price/(usd)", ["(usd)": "$1"]) == "price/$1")
        #expect(try twisted("a[b", ["[": "\\"]) == "a\\b")
        #expect(try twisted("v1+/x", ["v1+": "v2"]) == "v2/x")
        #expect(try twisted("a.b", [".*": "x"]) == "a.b")
    }

    @Test func theOriginationTextIsLookedForInItsLetterCase() throws {
        #expect(try twisted("http://QA1.example.com/orders", ["qa1": "qa2"]) == "http://QA1.example.com/orders")
    }

    @Test func theOriginationTextIsLookedForInTheTargetAsItIsWritten() throws {
        #expect(try twisted("a%20b", ["a b": "x"]) == "a%20b")
        #expect(try twisted("a%20b", ["a%20b": "x"]) == "x")
    }

    @Test func aDestinationTextCanBeEmpty() throws {
        #expect(try twisted("http://api-qa.example.com/orders", ["-qa": ""]) == "http://api.example.com/orders")
    }

    @Test func aPairWithoutAnOriginationTextNeverApplies() throws {
        #expect(try twisted("plain/zero", ["": "x"]) == "plain/zero")
        #expect(try twisted("plain/one", ["": "x", "one": "two"]) == "plain/two")
    }

    @Test func aConfigurationWithoutPairsLeavesTheTargetAsItIs() throws {
        #expect(try twisted("plain/zero", [:]) == "plain/zero")
    }

    @Test func aTwistedTargetIsReadAnew() throws {
        let absolute = try Target(twisted("billing/invoices", ["billing": "http://billing.example.com"]))
        let relative = try Target(twisted("http://qa1.example.com/orders", ["http://qa1.example.com/": ""]))

        #expect(absolute.isAbsolute)
        #expect(absolute.text == "http://billing.example.com/invoices")
        #expect(relative.isAbsolute == false)
        #expect(relative.text == "orders")
    }
}
