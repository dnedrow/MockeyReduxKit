@testable import DeviceMockeyLib
import Testing

/// The scenarios of "Service lookup by mock URL and real URLs", "The most specific service is selected", and
/// "Only an absolute target is looked up" of the specification `request-routing`, and the cases of
/// `RoutingTableTest` of Mockey Redux that hold for URLs.
struct RoutingTableTests {
    private func table(_ services: Service...) -> RoutingTable {
        RoutingTable(Definitions(services: services))
    }

    private func service(_ name: String, _ mockURL: String, _ realURLs: String...) throws -> Service {
        try Mock.service(name, mockURL: mockURL, realURLs: realURLs)
    }

    /// Returns the values of the variables of a candidate, each under its name.
    private func values(of candidate: Candidate?) -> [String: String]? {
        candidate.map { Dictionary($0.variables.map { ($0.name, $0.value) }) { first, _ in first } }
    }

    @Test func aServiceIsACandidateThroughARealURL() throws {
        let customers = try service("Customers", "customer/{id}", "http://api.example.com/customers/{id}")

        let candidates = table(customers).candidates(for: Target("http://api.example.com/customers/7"))

        #expect(candidates.map(\.service) == [customers])
        #expect(values(of: candidates.first) == ["id": "7"])
    }

    @Test func aServiceIsACandidateThroughAnAbsoluteMockURLPattern() throws {
        let orders = try service("Orders", "http://api.example.com/orders")

        #expect(table(orders).route(Target("http://api.example.com/orders"))?.service == orders)
    }

    @Test func aServiceIsACandidateThroughAnyOfItsRealURLs() throws {
        let customers = try service(
            "Customers",
            "customer/{id}",
            "http://qa1.example.com/customers/{id}",
            "http://qa2.example.com/customers/{id}"
        )

        #expect(table(customers).route(Target("http://qa2.example.com/customers/7"))?.service == customers)
        #expect(table(customers).route(Target("http://qa1.example.com/customers/7"))?.service == customers)
    }

    @Test func aRelativeMockURLPatternIsNotReachedByAURL() throws {
        let customers = try service("Customers", "customer/{id}")

        #expect(table(customers).candidates(for: Target("https://api.example.com/customer/7")).isEmpty)
    }

    @Test func aServiceIsACandidateOnceThroughItsMostSpecificPattern() throws {
        let customers = try service(
            "Customers", "http://api.example.com/{kind}/{key}", "http://api.example.com/customers/{id}"
        )

        let candidates = table(customers).candidates(for: Target("http://api.example.com/customers/7"))

        #expect(candidates.count == 1)
        #expect(values(of: candidates.first) == ["id": "7"])
        #expect(candidates.first?.variableCount == 1)
        #expect(candidates.first?.literalLength == "http://api.example.com/customers/".count)
    }

    @Test func theMostSpecificPatternOfAServiceCanBeItsMockURL() throws {
        let customers = try service(
            "Customers", "http://api.example.com/customers/{id}", "http://api.example.com/{resource}/{id}"
        )

        let candidates = table(customers).candidates(for: Target("http://api.example.com/customers/7"))

        #expect(candidates.count == 1)
        #expect(values(of: candidates.first) == ["id": "7"])
    }

    @Test func aMockURLAndARealURLThatAreTheSameGiveOneCandidate() throws {
        let backend = try service("proxy root", "http://127.0.0.1:18091/backend", "http://127.0.0.1:18091/backend")

        let candidates = table(backend).candidates(for: Target("http://127.0.0.1:18091/backend"))

        #expect(candidates.map(\.service.name) == ["proxy root"])
    }

    @Test func aTargetThatNoPatternMatchesHasNoCandidate() throws {
        let customers = try service("Customers", "customer/{id}", "http://api.example.com/customers/{id}")

        #expect(table(customers).candidates(for: Target("http://api.example.com/orders/7")).isEmpty)
        #expect(table(customers).route(Target("http://api.example.com/orders/7")) == nil)
        #expect(table().route(Target("http://api.example.com/customers/7")) == nil)
    }

    @Test func aTargetIsComparedInItsNormalizedForm() throws {
        let routes = try table(service("Customers", "customer/{id}", "http://api.example.com/customers/{id}"))

        #expect(values(of: routes.route(Target("HTTP://API.example.com:80/customers/7"))) == ["id": "7"])
        #expect(values(of: routes.route(Target("http://api.example.com/Customers/Ab%2012/"))) == ["id": "Ab 12"])
    }

    @Test func aRealURLWithAnEscapeLeadsToItsService() throws {
        let search = try service("Search", "search", "http://api.example.com/search/hello%20world")

        #expect(table(search).route(Target("http://api.example.com/search/hello%20world"))?.service == search)
    }

    @Test func aLiteralSegmentBeatsAVariable() throws {
        let summary = try service("A", "", "https://api.example.com/cid/{customerId}/feature/summary")
        let feature = try service("B", "", "https://api.example.com/cid/{customerId}/feature/{featureId}")
        let target = Target("https://api.example.com/cid/42/feature/summary")

        #expect(table(summary, feature).route(target)?.service == summary)
        #expect(table(feature, summary).route(target)?.service == summary)
        #expect(table(summary, feature).candidates(for: target).map(\.service.name) == ["A", "B"])
    }

    @Test func theVariablePatternStillServesOtherValues() throws {
        let summary = try service("A", "", "https://api.example.com/cid/{customerId}/feature/summary")
        let feature = try service("B", "", "https://api.example.com/cid/{customerId}/feature/{featureId}")

        let selected = table(summary, feature).route(Target("https://api.example.com/cid/42/feature/details"))

        #expect(selected?.service == feature)
        #expect(values(of: selected) == ["customerId": "42", "featureId": "details"])
    }

    @Test func amongPatternsThatAreEquallySpecificTheServiceThatComesFirstWins() throws {
        let first = try service("first", "", "https://api.example.com/users")
        let second = try service("second", "", "https://api.example.com/users")
        let target = Target("https://api.example.com/users")

        #expect(table(first, second).route(target)?.service == first)
        #expect(table(second, first).route(target)?.service == second)
        #expect(table(first, second).candidates(for: target).map(\.service.name) == ["first", "second"])
    }

    @Test func variablesWithOtherNamesAreEquallySpecific() throws {
        let first = try service("first", "", "https://api.example.com/{resource}/7")
        let second = try service("second", "", "https://api.example.com/{kind}/7")

        #expect(table(first, second).route(Target("https://api.example.com/orders/7"))?.service == first)
        #expect(table(second, first).route(Target("https://api.example.com/orders/7"))?.service == second)
    }

    @Test func fewerVariablesBeatMoreLiteralCharacters() throws {
        let long = try service(
            "two variables", "", "https://api.example.com/inventory/warehouses/{warehouse}/items/{item}"
        )
        let short = try service("one variable", "", "https://api.example.com/{area}/warehouses/7/items/9")
        let target = Target("https://api.example.com/inventory/warehouses/7/items/9")

        #expect(table(long, short).route(target)?.service == short)
    }

    @Test func amongPatternsWithAsManyVariablesTheOneWithMoreLiteralCharactersWins() throws {
        let item = try service("item of orders", "", "https://api.example.com/orders/{id}")
        let seventh = try service("seventh of anything", "", "https://api.example.com/{resource}/7")
        let target = Target("https://api.example.com/orders/7")

        #expect(table(item, seventh).route(target)?.service == item)
        #expect(table(seventh, item).route(target)?.service == item)
    }

    @Test func aServiceCompetesWithThePatternThatMatchesAndNotWithItsOtherPatterns() throws {
        let catchAll = try service(
            "catch-all", "http://api.example.com/{resource}/{id}", "http://api.example.com/customers/1"
        )
        let customers = try service("Customers", "customer/{id}", "http://api.example.com/customers/{id}")

        #expect(table(catchAll, customers).route(Target("http://api.example.com/customers/7"))?.service == customers)
        #expect(table(catchAll, customers).route(Target("http://api.example.com/customers/1"))?.service == catchAll)
    }

    @Test func theWholeTargetDecidesBetweenNestedPaths() throws {
        let short = try service("nested short", "", "https://api.example.com/nest")
        let long = try service("nested long", "", "https://api.example.com/nest/deep")
        let routes = table(short, long)

        #expect(routes.candidates(for: Target("https://api.example.com/nest/deep")).map(\.service) == [long])
        #expect(routes.candidates(for: Target("https://api.example.com/nest")).map(\.service) == [short])
    }

    @Test func noServiceIsLookedUpForAURLWithoutAScheme() throws {
        let customers = try service("Customers", "customer/{id}")

        #expect(table(customers).candidates(for: Target("customer/7")).isEmpty)
        #expect(table(customers).route(Target("customer/7")) == nil)
        #expect(URLPattern("customer/{id}").match(Target("customer/7")) != nil)
    }

    @Test func noServiceIsLookedUpForAURLOfAnotherScheme() throws {
        let files = try service("Files", "ftp://files.example.com/report")

        #expect(table(files).route(Target("ftp://files.example.com/report")) == nil)
        #expect(URLPattern("ftp://files.example.com/report").match(Target("ftp://files.example.com/report")) != nil)
    }

    @Test func noServiceIsLookedUpForATargetFromWhichTwistingTookTheScheme() throws {
        let customers = try service("Customers", "customer/{id}")
        let definitions = try Mock.twisting(["https://api.example.com/customers/": "customer/"], services: [customers])

        let target = Target(definitions.twisted("https://api.example.com/customers/7"))

        #expect(target.text == "customer/7")
        #expect(RoutingTable(definitions).route(target) == nil)
    }
}
