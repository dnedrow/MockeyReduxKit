@testable import DeviceMockeyLib
import Testing

/// The scenarios of "URL pattern matching" and "Target normalization for matching" of the specification
/// `request-routing`, and the cases of `UrlPatternTest` of Mockey Redux.
struct URLPatternTests {
    /// Returns the value of each variable when the pattern matches the target, and `nil` when it does not.
    private func match(_ pattern: String, _ target: String) -> [String: String]? {
        URLPattern(pattern).match(Target(target)).map { variables in
            Dictionary(variables.map { ($0.name, $0.value) }) { first, _ in first }
        }
    }

    @Test func aVariableMatchesOneSegment() {
        let pattern = "https://api.example.com/customer/{customerId}"

        #expect(match(pattern, "https://api.example.com/customer/Ab12") == ["customerId": "Ab12"])
        #expect(match("customer/{customerId}", "customer/Ab12") == ["customerId": "Ab12"])
    }

    @Test func aVariableDoesNotSpanSegments() {
        #expect(match("https://api.example.com/id/{ID}/test", "https://api.example.com/id/23/otherid/23/test") == nil)
        #expect(match("customer/{id}", "customer/a/b") == nil)
    }

    @Test func aSlashThatAnEscapeStandsForEndsAVariableToo() {
        #expect(match("customer/{id}", "customer/a%2Fb") == nil)
        #expect(match("customer/{first}/{second}", "customer/a%2Fb") == ["first": "a", "second": "b"])
    }

    @Test(arguments: [
        ("https://api.example.com/customer/{id}", "https://api.example.com/customer/123/orders"),
        ("customer/{id}", "api/customer/123"),
        ("customer/{id}/orders", "customer/123"),
        ("customer/{id}/orders", "customer/123/orders2"),
        ("customer", "customers"),
        ("customers", "customer"),
        ("customer", "xcustomer")
    ])
    func theWholeTargetMustMatch(pattern: String, target: String) {
        #expect(match(pattern, target) == nil)
    }

    @Test func severalVariablesEachGetTheirValueInTheOrderOfThePattern() {
        let pattern = URLPattern("http://example.com/hotels/{hotel}/bookings/{booking}")

        let variables = pattern.match(Target("http://example.com/hotels/1/bookings/42"))

        #expect(variables == [
            URLPattern.Variable(name: "hotel", value: "1"), URLPattern.Variable(name: "booking", value: "42")
        ])
    }

    @Test func aVariableBesideLiteralTextMatchesWhatStandsBetween() {
        let pattern = "https://api.example.com/report-{year}.json"

        #expect(match(pattern, "https://api.example.com/report-2026.json") == ["year": "2026"])
        #expect(match("reports/report-{year}.json", "reports/Report-2024.JSON") == ["year": "2024"])
        #expect(match("ab{x}ab", "abcab") == ["x": "c"])
    }

    @Test(arguments: [
        ("reports/report-{year}.json", "reports/report-2024.xml"),
        ("reports/report-{year}.json", "reports/summary-2024.json"),
        ("reports/report-{year}.json", "reports/report-.json"),
        ("v{major}", "v"),
        ("{name}.json", ".json"),
        ("ab{x}ab", "ab"),
        ("ab{x}ab", "abab")
    ])
    func literalTextAroundAVariableInOneSegmentMustMatch(pattern: String, target: String) {
        #expect(match(pattern, target) == nil)
    }

    @Test func aPatternWithoutVariablesMatchesItsOwnTextAndYieldsNoValues() {
        #expect(match("orders/list", "orders/list") == [:])
        #expect(match("orders/list", "orders/other") == nil)
    }

    @Test func aVariableNeedsAtLeastOneCharacter() {
        #expect(match("customer/{id}", "customer/") == nil)
        #expect(match("customer/{id}", "customer") == nil)
        #expect(match("customer/{id}/orders", "customer//orders") == nil)
        #expect(match("report-{year}.json", "report-.json") == nil)
        #expect(match("customer/{id}", "customer/7") == ["id": "7"])
    }

    @Test func literalTextMatchesInAnyLetterCase() {
        #expect(match("customer/{id}", "CUSTOMER/123") == ["id": "123"])
        #expect(match("Customer/{id}/Orders", "customer/123/ORDERS") == ["id": "123"])
        #expect(match("http://API.example.com/Users", "HTTP://api.EXAMPLE.com/users") == [:])
        #expect(match("café/ÉCOLE/straße", "CAFÉ/école/STRAßE") == [:])
    }

    @Test func aValueKeepsTheLetterCaseOfTheTarget() {
        #expect(match("CUSTOMER/{ID}", "customer/aBc-DeF") == ["ID": "aBc-DeF"])
    }

    @Test func aValueIsPercentDecoded() {
        #expect(match("text-customer/{id}", "text-customer/%7B123%7D") == ["id": "{123}"])
        #expect(match("people/{name}/profile", "people/Jane%20Doe%20%C3%A9/profile") == ["name": "Jane Doe é"])
        #expect(match("customer/{id}", "customer/a%2520b") == ["id": "a%20b"])
    }

    @Test func theDefaultPortIsTheSameAsNoPort() {
        #expect(match("http://api.example.com/users", "http://api.example.com:80/users") != nil)
        #expect(match("http://api.example.com:80/users", "http://api.example.com/users") != nil)
        #expect(match("https://api.example.com:443/users", "https://api.example.com/users") != nil)
        #expect(match("https://api.example.com", "https://api.example.com:443/") != nil)
        #expect(match("http://api.example.com/users", "http://api.example.com:8080/users") == nil)
        #expect(match("http://api.example.com:8080/users", "http://api.example.com/users") == nil)
        #expect(match("http://api.example.com/users", "https://api.example.com/users") == nil)
    }

    @Test func theLetterCaseAndASlashAtTheEndOfTheTargetAreIgnored() {
        let pattern = "https://api.example.com/customers/{id}"

        #expect(match(pattern, "https://API.Example.com/Customers/123/") == ["id": "123"])
        #expect(match("customer/{id}", "Customer/123/") == ["id": "123"])
    }

    @Test func oneSlashAtTheStartAndOneAtTheEndOfThePatternAreIgnored() {
        #expect(match("/customer/{id}/", "customer/123") == ["id": "123"])
        #expect(match("customer/{id}/", "/customer/123") == ["id": "123"])
        #expect(match("http://api.example.com/users/", "http://api.example.com/users") == [:])
        #expect(match("http://api.example.com/", "http://api.example.com") == [:])
        #expect(match("customer/{id}//", "customer/123") == nil)
        #expect(match("//customer/{id}", "customer/123") == nil)
    }

    @Test func theSlashesAfterTheSchemeOfAPatternAreKept() {
        #expect(match("http://", "http://") == [:])
        #expect(match("http://", "http:/") == nil)
        #expect(match("http://", "http:") == nil)
    }

    @Test func percentEscapesInTheLiteralTextOfAPatternAreDecoded() {
        let pattern = "https://api.example.com/hello world"

        #expect(match(pattern, "https://api.example.com/hello%20world") == [:])
        #expect(match("http://api.example.com/hello%20world", "http://api.example.com/hello%20world") == [:])
        #expect(match("http://api.example.com/hello%20world", "http://api.example.com/hello world") == [:])
        #expect(match("reports/100%25", "reports/100%25") == [:])
        #expect(match("caf%C3%A9/{id}", "CAFÉ/7") == ["id": "7"])
        #expect(match("reports/a%2520b", "reports/a%20b") == nil)
        #expect(match("reports/a%2520b", "reports/a%2520b") == [:])
    }

    @Test func aBraceThatAnEscapeStandsForIsLiteralText() {
        let pattern = "http://api.example.com/customer/%7Bid%7D"

        #expect(match(pattern, "http://api.example.com/customer/%7Bid%7D") == [:])
        #expect(match(pattern, "http://api.example.com/customer/{id}") == [:])
        #expect(match(pattern, "http://api.example.com/customer/7") == nil)
    }

    @Test func aPlusSignInAPatternIsAPlusSign() {
        #expect(match("search/c++", "search/c++") == [:])
        #expect(match("search/c++", "search/c%2B%2B") == [:])
        #expect(match("search/a+b", "search/a b") == nil)
        #expect(match("search/a+b", "search/a%20b") == nil)
    }

    @Test func aVariableCanStandForAHost() {
        #expect(match("http://{host}/users", "http://api.example.com/users") == ["host": "api.example.com"])
        #expect(match("http://{host}/users", "http://api.example.com:8080/users") == ["host": "api.example.com:8080"])
        #expect(match("https://{env}.EXAMPLE.com/users", "https://QA1.example.com/users") == ["env": "QA1"])
    }

    @Test func theDefaultPortAfterAVariableIsTheSameAsNoPort() {
        let host = ["host": "api.example.com"]

        #expect(match("http://{host}:80/users", "http://api.example.com/users") == host)
        #expect(match("http://{host}:80/users", "http://api.example.com:80/users") == host)
        #expect(match("http://{host}:80", "http://api.example.com/") == host)
        #expect(match("http://{host}:8080/users", "http://api.example.com:8080/users") == host)
        #expect(match("http://{host}:8080/users", "http://api.example.com/users") == nil)
    }

    @Test func aPortIsOnlyLeftOutWhereItEndsTheHostOfAnAbsolutePattern() {
        #expect(match("localhost:80/users", "localhost/users") == nil)
        #expect(match("localhost:80/users", "localhost:80/users") == [:])
        #expect(match("http://api.example.com/a:80/b", "http://api.example.com/a/b") == nil)
        #expect(match("http://api.example.com:80{x}/users", "http://api.example.com/users") == nil)
        #expect(match("http://api.example.com:80{x}/users", "http://api.example.com:8080/users") == ["x": "80"])
        #expect(match("{scheme}://api.example.com:80/users", "http://api.example.com:80/users") == nil)
        #expect(match("{scheme}://api.example.com/users", "http://api.example.com:80/users") == ["scheme": "http"])
    }

    @Test func aVariableBeforeLiteralTextEndsWhereThatTextFirstOccurs() {
        #expect(match("{a}-{b}", "1-2-3") == ["a": "1", "b": "2-3"])
        #expect(match("files/{name}.{extension}", "files/archive.tar.gz") == ["name": "archive", "extension": "tar.gz"])
        #expect(match("files/{name}.TAR.{extension}", "files/archive.tar.GZ") == ["name": "archive", "extension": "GZ"])
        #expect(match("{a}a{b}a", "xayaza") == ["a": "x", "b": "yaz"])
        #expect(match("{a}-{b}", "12") == nil)
        #expect(match("{a}-{b}", "1-") == nil)
        #expect(match("{a}-{b}", "-2") == nil)
        #expect(match("{a}-{b}", "--2") == ["a": "-", "b": "2"])
    }

    @Test func aVariableBeforeAnotherVariableTakesOneCharacter() {
        #expect(match("{a}{b}", "xyz") == ["a": "x", "b": "yz"])
        #expect(match("{a}{b}{c}", "xyz!") == ["a": "x", "b": "y", "c": "z!"])
        #expect(match("{a}{b}", "x") == nil)
        #expect(match("{a}{b}{c}", "xy") == nil)
        #expect(match("{a}{b}-{c}", "xy-z") == ["a": "x", "b": "y", "c": "z"])
    }

    @Test func bracesWithoutANameAreLiteralText() {
        #expect(match("a/{}/b", "a/{}/b") == [:])
        #expect(match("a/{}/b", "a/1/b") == nil)
        #expect(match("a/{id", "a/{id") == [:])
        #expect(match("a/{id", "a/1") == nil)
        #expect(match("a/id}", "a/id}") == [:])
        #expect(match("a/{b/c}", "a/{b/c}") == [:])
        #expect(match("a/{b/c}", "a/1") == nil)
    }

    @Test func aNameIsWhatStandsBetweenTheInnermostBraces() {
        #expect(match("a/{{id}}", "a/{5}") == ["id": "5"])
        #expect(match("a/{{id}}", "a/5") == nil)
        #expect(URLPattern("{some-id}/{x.y}/{a b}").variableNames == ["some-id", "x.y", "a b"])
    }

    @Test func aNameThatIsUsedTwiceHasTheValueOfItsFirstUse() {
        #expect(match("orders/{id}/items/{id}", "orders/1/items/2") == ["id": "1"])
        #expect(URLPattern("orders/{id}/items/{id}").variableNames == ["id", "id"])
        #expect(URLPattern("orders/{id}/items/{id}").variableCount == 2)
    }

    @Test func theEmptyPatternMatchesTheEmptyTargetOnly() {
        #expect(match("", "") == [:])
        #expect(match("", "/") == [:])
        #expect(match("/", "") == [:])
        #expect(match("", "customer") == nil)
        #expect(match("customer", "") == nil)
        #expect(match("{id}", "") == nil)
    }

    @Test func emptyPartsOfAPathMustBeInPatternAndTarget() {
        #expect(match("a//b", "a//b") == [:])
        #expect(match("a//b", "a/b") == nil)
        #expect(match("a/b", "a//b") == nil)
        #expect(match("a/{x}/b", "a//b") == nil)
    }

    @Test(arguments: [
        "customer/{id}",
        "http://api.example.com:80/hello%20world/",
        "http://127.0.0.1:18091/customer/%7Bx%7D",
        "https://api.example.com/a+b/100%25/{x}{y}/caf%C3%A9",
        "/a//b/{}/",
        ""
    ])
    func aPatternMatchesItsOwnText(pattern: String) {
        #expect(match(pattern, pattern) != nil)
    }

    @Test func aPatternTellsHowSpecificItIs() {
        let summary = URLPattern("api/cid/{customerId}/feature/summary")
        let feature = URLPattern("api/cid/{customerId}/feature/{featureId}")

        #expect(summary.variableCount == 1)
        #expect(summary.literalLength == "api/cid//feature/summary".count)
        #expect(feature.variableCount == 2)
        #expect(feature.literalLength == "api/cid//feature/".count)
    }

    @Test func theLiteralLengthIsCountedInTheFormThatIsCompared() {
        #expect(URLPattern("http://api.example.com:80/a%20b/").literalLength == "http://api.example.com/a b".count)
        #expect(URLPattern("{id}").literalLength == 0)
        #expect(URLPattern("").literalLength == 0)
        #expect(URLPattern("{a}/{b}").literalLength == 1)
        #expect(URLPattern("files/😀").literalLength == "files/😀".utf16.count)
    }

    @Test(.timeLimit(.minutes(1)))
    func aLongTargetThatDoesNotMatchIsRefusedQuickly() {
        let dashes = String(repeating: "-", count: 20_000)

        #expect(match("{a}-{b}-{c}-{d}-{e}-{f}-{g}-{h}x", dashes) == nil)
        #expect(match("{a}{b}{c}{d}{e}{f}{g}{h}x", dashes) == nil)
        #expect(match("{a}-{b}-{c}-{d}-{e}-{f}-{g}-{h}", dashes) != nil)
    }
}
