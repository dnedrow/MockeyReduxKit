import DeviceMockeyLib
import Testing

/// The scenarios of the requirements "Response modes" and "Match criteria".
struct DocumentValueTests {
    static let criteriaWithAnotherMember: [(String, String)] = [
        (#"{"type": "none", "text": "ABC123"}"#, "text"),
        (#"{"type": "text", "text": "ABC123", "source": "{}"}"#, "source"),
        (#"{"type": "rules", "source": "{}", "text": "ABC123"}"#, "text"),
        (#"{"type": "text", "text": "ABC123", "weight": 1}"#, "weight")
    ]

    @Test(arguments: zip(["proxy", "static", "dynamic"], [ResponseMode.proxy, .static, .dynamic]))
    func aResponseModeIsReadInLowerCase(text: String, mode: ResponseMode) throws {
        let read = try definitions(of: Document.withService(#""responseMode": "\#(text)""#))

        #expect(read.services.first?.responseMode == mode)
    }

    @Test(arguments: ["Static", "PROXY", "replay", ""])
    func aServiceWithAnotherResponseModeIsRefused(text: String) throws {
        let fault = try refusal(of: Document.withService(#""responseMode": "\#(text)""#))

        #expect(fault.invalidValuePath == "services[0].responseMode")
    }

    @Test func aPlanItemWithAnotherResponseModeIsRefused() throws {
        let items = #""items": [{"serviceName": "Orders", "responseMode": "Dynamic"}]"#

        #expect(try refusal(of: Document.withPlanMembers(items)).invalidValuePath == "plans[0].items[0].responseMode")
    }

    @Test func aTextCriterionIsRead() throws {
        let read = try definitions(of: Document.withCriterion(#"{"type": "text", "text": "ABC123"}"#))

        #expect(try read.onlyScenario.matchCriterion == .text(.holding("ABC123")))
    }

    @Test func aRuleSetCriterionIsRead() throws {
        let read = try definitions(of: Document.withCriterion(#"{"type": "rules", "source": "{\"url\":[]}"}"#))

        #expect(try read.onlyScenario.matchCriterion == .rules(source: #"{"url":[]}"#))
    }

    @Test func aCriterionOfTheTypeNoneIsNoCriterion() throws {
        let read = try definitions(of: Document.withCriterion(#"{"type": "none"}"#))

        #expect(try read.onlyScenario.matchCriterion == MatchCriterion.none)
    }

    @Test(arguments: [" ", "", "\\t \\n"])
    func aBlankTextCriterionIsRefused(text: String) throws {
        let fault = try refusal(of: Document.withCriterion(#"{"type": "text", "text": "\#(text)"}"#))

        #expect(fault.invalidValuePath == "services[0].scenarios[0].matchCriterion.text")
    }

    @Test(arguments: ["regex", "Text", ""])
    func aCriterionOfAnUnknownTypeIsRefused(type: String) throws {
        let fault = try refusal(of: Document.withCriterion(#"{"type": "\#(type)", "text": "A.C"}"#))

        #expect(fault.invalidValuePath == "services[0].scenarios[0].matchCriterion.type")
    }

    @Test(arguments: zip([#"{"type": "text"}"#, #"{"type": "rules"}"#, "{}"], ["text", "source", "type"]))
    func aCriterionThatLacksItsMemberIsRefused(criterion: String, member: String) throws {
        let fault = try refusal(of: Document.withCriterion(criterion))

        #expect(fault == .missingMember(path: "services[0].scenarios[0].matchCriterion.\(member)"))
    }

    @Test(arguments: criteriaWithAnotherMember)
    func aCriterionWithAMemberOfAnotherTypeIsRefused(criterion: String, member: String) throws {
        let fault = try refusal(of: Document.withCriterion(criterion))

        #expect(fault == .unknownMember(path: "services[0].scenarios[0].matchCriterion.\(member)"))
    }
}
