import DeviceMockeyLib
import Testing

/// The scenarios of the requirements "Format version" and "A refused document is explained".
struct DocumentRefusalTests {
    @Test func aDocumentWithoutAFormatVersionIsADocumentOfTheFirstVersion() throws {
        let document = #"{"services": [{"id": "svc-orders", "name": "Orders", "mockUrl": "orders"}]}"#

        #expect(try definitions(of: document).services.map(\.name) == ["Orders"])
    }

    @Test func aFormatVersionThatIsNullIsNoFormatVersion() throws {
        #expect(try definitions(of: #"{"formatVersion": null}"#) == Definitions.empty)
    }

    @Test func aDocumentOfANewerFormatIsRefusedWithTheVersionsThatAreRead() throws {
        let fault = try refusal(of: #"{"formatVersion": 2, "services": []}"#)

        #expect(fault == .unsupportedFormatVersion(found: 2, supported: 1...1))
        #expect(fault.description.contains("format version 2"))
        #expect(fault.description.contains("format version 1"))
    }

    @Test func aDocumentOfANewerFormatIsRefusedForItsVersionBeforeItsMembersAreLookedAt() throws {
        let fault = try refusal(of: #"{"formatVersion": 3, "streams": [], "services": "none"}"#)

        #expect(fault == .unsupportedFormatVersion(found: 3, supported: 1...1))
    }

    @Test(arguments: ["0", "-1", "1.5", #""1""#, "true", "[1]"])
    func aFormatVersionThatIsNoWholeNumberAboveZeroIsRefused(version: String) throws {
        let fault = try refusal(of: #"{"formatVersion": \#(version)}"#)

        #expect(fault.invalidValuePath == "formatVersion")
    }

    @Test(arguments: ["<mockservice/>", "", "{", #"{"services": [}"#, "{'services': []}", "not a document"])
    func aTextThatIsNotJSONIsRefused(text: String) throws {
        let fault = try refusal(of: text)

        #expect(fault.isNotJSON)
        #expect(fault.description.contains("is not JSON"))
    }

    @Test(arguments: ["[]", #"[{"formatVersion": 1}]"#])
    func jsonThatIsNoObjectIsRefused(text: String) throws {
        let fault = try refusal(of: text)

        #expect(fault == .notAnObject)
        #expect(fault.description.contains("is not a JSON object"))
    }

    @Test func aMemberWithAValueThatItCannotHaveIsNamed() throws {
        let fault = try refusal(of: #"{"services": "none"}"#)

        #expect(fault.invalidValuePath == "services")
        #expect(fault.description.contains("'services'"))
    }

    @Test(arguments: [
        (Document.withScenarioMembers(#""statusCode": "created""#), "services[0].scenarios[0].statusCode"),
        (Document.withScenarioMembers(#""headers": {"Accept": "*/*"}"#), "services[0].scenarios[0].headers"),
        (Document.withService(#""requestRulesEnabled": "yes""#), "services[0].requestRulesEnabled"),
        (Document.withService(#""tags": "smoke""#), "services[0].tags"),
        (#"{"services": [{"id": "svc-1", "name": null, "mockUrl": "orders"}]}"#, "services[0].name")
    ])
    func aMemberOfADefinitionWithAValueThatItCannotHaveIsNamed(document: String, path: String) throws {
        #expect(try refusal(of: document).invalidValuePath == path)
    }

    @Test func oneFaultInALongDocumentRefusesTheWholeDocument() throws {
        let complete = (1...9).map { #"{"id": "svc-\#($0)", "name": "Service \#($0)", "mockUrl": "service/\#($0)"}"# }
        let services = complete + [#"{"id": "svc-10", "name": "Service 10"}"#]

        let fault = try refusal(of: #"{"services": [\#(services.joined(separator: ", "))]}"#)

        #expect(fault == .missingMember(path: "services[9].mockUrl"))
    }
}
