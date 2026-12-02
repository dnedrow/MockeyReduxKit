import Foundation
import Testing

struct FixtureTests {
    @Test func theExportOfAServerWithoutDefinitionsIsInTheTestBundle() throws {
        #expect(try Fixture.empty.data == Data("{\n  \"formatVersion\": 1\n}\n".utf8))
    }

    @Test(arguments: Fixture.allCases)
    func everyFixtureIsInTheTestBundle(fixture: Fixture) throws {
        #expect(try fixture.data.isEmpty == false)
    }
}
