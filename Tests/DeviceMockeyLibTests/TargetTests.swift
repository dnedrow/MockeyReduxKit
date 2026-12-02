@testable import DeviceMockeyLib
import Testing

/// What makes a target absolute, and the form in which targets are compared, with the cases of `TargetTest` of
/// Mockey Redux.
struct TargetTests {
    private func normalized(_ target: String) -> String {
        Target(target).normalized
    }

    @Test(arguments: [
        "http://api.example.com/users", "https://api.example.com", "HTTP://API.EXAMPLE.COM", "hTTps://x/y", "http://"
    ])
    func aTargetThatBeginsWithAnHTTPSchemeIsAbsolute(target: String) {
        #expect(Target(target).isAbsolute)
    }

    @Test(arguments: [
        "customer/123",
        "",
        "api.example.com/users",
        "127.0.0.1:18091/stub/echo",
        "prefix/http://api.example.com/users",
        "/http://api.example.com/users",
        " http://api.example.com",
        "http:/api.example.com",
        "http:api.example.com",
        "httpx://api.example.com",
        "ftp://files.example.com/a",
        "http%3A%2F%2Fapi.example.com"
    ])
    func everyOtherTargetIsNotAbsolute(target: String) {
        #expect(Target(target).isAbsolute == false)
    }

    @Test func aTargetKeepsItsTextAsItIsWritten() {
        let target = Target("HTTPS://Api.Example.com:443/hello%20world/")

        #expect(target.text == "HTTPS://Api.Example.com:443/hello%20world/")
        #expect(target.normalized == "HTTPS://Api.Example.com/hello world")
    }

    @Test func theDefaultPortOfTheSchemeIsLeftOut() {
        #expect(normalized("http://api.example.com:80/users") == "http://api.example.com/users")
        #expect(normalized("https://api.example.com:443/users") == "https://api.example.com/users")
        #expect(normalized("http://api.example.com:80") == "http://api.example.com")
        #expect(normalized("http://api.example.com:80/") == "http://api.example.com")
        #expect(normalized("HTTPS://Api.Example.com:443/a") == "HTTPS://Api.Example.com/a")
    }

    @Test(arguments: [
        "http://api.example.com:8080/users",
        "http://api.example.com:443/users",
        "https://api.example.com:80/users",
        "http://api.example.com:800",
        "http://api.example.com:99999999999/a",
        "http://api.example.com:0/users"
    ])
    func anyOtherPortIsKept(target: String) {
        #expect(normalized(target) == target)
    }

    @Test func anEmptyPortAndAPortWithLeadingZerosAreReadAsNumbers() {
        #expect(normalized("http://api.example.com:/users") == "http://api.example.com/users")
        #expect(normalized("http://api.example.com:080/users") == "http://api.example.com/users")
    }

    @Test func thePortIsWhatFollowsTheLastColonBeforeTheFirstSlash() {
        #expect(normalized("http://[::1]:80/a") == "http://[::1]/a")
        #expect(normalized("http://[::1]/a") == "http://[::1]/a")
        #expect(normalized("http://[::80]/a") == "http://[::80]/a")
        #expect(normalized("http://jane:80@api.example.com/a") == "http://jane:80@api.example.com/a")
        #expect(normalized("http://jane:pw@api.example.com:80/a") == "http://jane:pw@api.example.com/a")
        #expect(normalized("http://api.example.com/a:80") == "http://api.example.com/a:80")
        #expect(normalized("http://api.example.com/a:80/b") == "http://api.example.com/a:80/b")
    }

    @Test func aPortThatAnEscapeSpellsIsAPort() {
        #expect(normalized("http://api.example.com%3A80/a") == "http://api.example.com/a")
    }

    @Test func aTargetThatIsNotAbsoluteHasNoPort() {
        #expect(normalized("localhost:80/users") == "localhost:80/users")
        #expect(normalized("prefix/http://api.example.com:80/users") == "prefix/http://api.example.com:80/users")
        #expect(normalized("http%3A//api.example.com:80/users") == "http://api.example.com:80/users")
    }

    @Test func oneSlashAtTheStartAndOneAtTheEndAreLeftOut() {
        #expect(normalized("Customer/123/") == "Customer/123")
        #expect(normalized("/customer/123") == "customer/123")
        #expect(normalized("/customer/123/") == "customer/123")
        #expect(normalized("http://api.example.com/users/") == "http://api.example.com/users")
        #expect(normalized("http://api.example.com/") == "http://api.example.com")
    }

    @Test func noMoreThanOneSlashIsLeftOutAtEitherEnd() {
        #expect(normalized("//customer/123//") == "/customer/123/")
        #expect(normalized("a//b") == "a//b")
        #expect(normalized("/").isEmpty)
        #expect(normalized("//").isEmpty)
        #expect(normalized("///") == "/")
        #expect(normalized("http://api.example.com//") == "http://api.example.com/")
    }

    @Test func aSlashThatAnEscapeStandsForCountsAsASlash() {
        #expect(normalized("%2Fcustomer/123%2F") == "customer/123")
    }

    @Test func theSlashesAfterTheSchemeAreKept() {
        #expect(normalized("http://") == "http://")
        #expect(normalized("http:///") == "http://")
        #expect(normalized("https://") == "https://")
    }

    @Test func theLetterCaseIsKept() {
        #expect(normalized("Customer/Ab12") == "Customer/Ab12")
        #expect(normalized("HTTP://Api.Example.COM/Users") == "HTTP://Api.Example.COM/Users")
    }

    @Test func aTargetIsComparedOnePartOfItsPathAtATime() {
        #expect(Target("http://api.example.com/users/7/").segments.map { String(scalars: $0) }
            == ["http:", "", "api.example.com", "users", "7"])
        #expect(Target("").segments.map { String(scalars: $0) } == [""])
        #expect(Target("a%2Fb").segments.map { String(scalars: $0) } == ["a", "b"])
    }
}
