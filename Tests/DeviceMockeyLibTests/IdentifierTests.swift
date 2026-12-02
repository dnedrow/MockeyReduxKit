import DeviceMockeyLib
import Testing

struct IdentifierTests {
    @Test(arguments: ["", " ", "\t", " \n "])
    func aBlankTextGivesNoIdentifier(text: String) {
        #expect(ServiceID(rawValue: text) == nil)
        #expect(ScenarioID(rawValue: text) == nil)
        #expect(PlanID(rawValue: text) == nil)
        #expect(TwistID(rawValue: text) == nil)
    }

    @Test func anIdentifierKeepsItsText() throws {
        let identifier = try #require(ServiceID(rawValue: " svc orders "))

        #expect(identifier.rawValue == " svc orders ")
    }

    @Test func identifiersWithTheSameTextAreEqual() throws {
        let first = try ScenarioID.named("scn-gold")
        let second = try ScenarioID.named("scn-gold")

        #expect(first == second)
        #expect(first.hashValue == second.hashValue)
        #expect(try first != ScenarioID.named("scn-error"))
    }

    @Test(arguments: ["", "  ", "\n"])
    func aBlankTextIsNoNonBlankText(text: String) {
        #expect(NonBlankText(rawValue: text) == nil)
    }

    @Test func aTextThatIsNotBlankIsKeptAsItIs() throws {
        #expect(try NonBlankText.holding(" ABC123 ").rawValue == " ABC123 ")
    }
}
