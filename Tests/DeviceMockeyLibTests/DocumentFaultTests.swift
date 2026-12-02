import DeviceMockeyLib
import Foundation
import Testing

struct DocumentFaultTests {
    @Test(arguments: [
        (DocumentFault.notJSON(reason: "Unexpected character '<'."), ["is not JSON", "Unexpected character '<'."]),
        (.notAnObject, ["is not a JSON object"]),
        (.unsupportedFormatVersion(found: 2, supported: 1...1), ["format version 2", "the format version 1 only"]),
        (.unsupportedFormatVersion(found: 9, supported: 1...3), ["format version 9", "the format versions 1 to 3"]),
        (.missingMember(path: "services[0].id"), ["has no member 'services[0].id'"]),
        (.unknownMember(path: "history"), ["the member 'history'", "does not have"]),
        (.invalidValue(path: "services", reason: "It is no list."), ["'services'", "cannot have", "It is no list."]),
        (.halfSurrogatePair, ["half of a surrogate pair"])
    ])
    func theDescriptionOfAFaultNamesTheProblemAndTheMember(fault: DocumentFault, words: [String]) {
        for text in words {
            #expect(fault.description.contains(text), "'\(fault.description)' does not hold '\(text)'")
        }
        #expect(fault.errorDescription == fault.description)
        #expect(fault.localizedDescription == fault.description)
    }

    @Test func thePathOfAFaultLeadsThroughListsAndObjects() throws {
        let fault = try refusal(of: Document.withScenarioMembers(#""headers": [{"name": "Accept"}]"#))

        #expect(fault == .missingMember(path: "services[0].scenarios[0].headers[0].value"))
    }

    @Test func thePathOfAMemberOfTheDocumentIsItsName() throws {
        #expect(try refusal(of: #"{"history": []}"#) == .unknownMember(path: "history"))
    }
}
