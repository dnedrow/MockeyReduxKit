#if os(iOS)
@testable import DeviceMockey
import DeviceMockeyLib
import Testing

/// The search of the Services screen, for the requirement "Searching the services" of the specification
/// `service-screens`.
struct ServiceSearchTests {
    private let rows: [ServiceRow]

    /// The services `Customers`, with the real URL `http://qa1.example.com/customers/{id}` and the tag `crm`,
    /// and `Orders`, with the mock URL pattern `http://api.example.com/orders` and no tag.
    init() throws {
        rows = try Rows(StoreReading(
            definitions: Sample.definitions([Sample.customers(), Sample.orders()]),
            picks: .empty
        )).services
    }

    private func names(matching text: String) -> [String] {
        ServiceSearch.rows(rows, matching: text).map(\.name)
    }

    /// The scenario "Search by name".
    @Test func aServiceIsFoundByItsNameWithoutRegardToLetterCaseAndToTheWhitespaceAround() {
        #expect(names(matching: " CUST ") == ["Customers"])
    }

    /// The scenario "Search by URL".
    @Test func aServiceIsFoundByAPartOfARealURL() {
        #expect(names(matching: "qa1") == ["Customers"])
    }

    @Test func aServiceIsFoundByAPartOfItsMockURLPattern() {
        #expect(names(matching: "API.example") == ["Orders"])
        #expect(names(matching: "customer/{id}") == ["Customers"])
    }

    /// The scenario "Search by tag".
    @Test func aServiceIsFoundByATag() {
        #expect(names(matching: "crm") == ["Customers"])
        #expect(names(matching: "CRM") == ["Customers"])
    }

    /// The scenario "Nothing matches".
    @Test func noServiceIsListedWhenNothingMatches() {
        #expect(names(matching: "billing").isEmpty)
        #expect(ServiceSearch.term(of: " billing ") == "billing")
    }

    /// The scenario "Search text is cleared".
    @Test(arguments: ["", "   ", "\n\t"])
    func aBlankSearchTextListsEveryService(text: String) {
        #expect(names(matching: text) == ["Customers", "Orders"])
        #expect(ServiceSearch.term(of: text) == nil)
    }

    @Test func aTextThatSeveralServicesContainListsThemInTheirOrder() {
        #expect(names(matching: "example.com") == ["Customers", "Orders"])
    }

    @Test func oneServiceIsAskedAboutAsTheListIs() throws {
        let customers = try #require(rows.first)

        #expect(ServiceSearch.matches(customers, "cust"))
        #expect(ServiceSearch.matches(customers, ""))
        #expect(ServiceSearch.matches(customers, "orders") == false)
    }
}
#endif
