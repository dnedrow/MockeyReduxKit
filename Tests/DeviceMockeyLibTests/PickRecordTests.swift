@testable import DeviceMockeyLib
import Foundation
import Testing

/// The record of picks as bytes: what is written for picks, and what is read from bytes. Reading gives
/// nothing for everything that is no record of the format version 1, and it throws nothing.
struct PickRecordTests {
    private let customers: ServiceID
    private let orders: ServiceID
    private let gold: ScenarioID

    init() throws {
        customers = try .named("svc-Customers")
        orders = try .named("svc-Orders")
        gold = try .named("scn-gold")
    }

    /// Picks of all three settings for `Customers`, and of a delay for `Orders`.
    private var picks: Picks {
        var picks = Picks()
        picks.add(PickedSettings(defaultScenarioID: gold, responseMode: .static, delayMillis: 500), for: customers)
        picks.add(PickedSettings(delayMillis: 40), for: orders)
        return picks
    }

    /// Returns the record that the text is, or `nil` when it is none.
    private func record(_ text: String) -> PickRecord? {
        PickRecord(data: Data(text.utf8))
    }

    @Test func picksThatWereWrittenAreReadAsTheyWere() throws {
        let written = try PickRecord(fingerprint: "abc", picks: picks).data()

        let read = try #require(PickRecord(data: written))

        #expect(read.picks == picks)
        #expect(read.fingerprint == "abc")
        #expect(read == PickRecord(fingerprint: "abc", picks: picks))
    }

    @Test func theFingerprintThatWasWrittenIsGivenBackWithThePicks() throws {
        let fingerprint = try Sample.full().fingerprint()

        let read = try #require(PickRecord(data: PickRecord(fingerprint: fingerprint, picks: picks).data()))

        #expect(read.fingerprint == fingerprint)
    }

    @Test func aRecordIsAJSONTextWithSortedKeysIndentedAndWithALineFeedAtItsEnd() throws {
        let written = try PickRecord(fingerprint: "abc", picks: picks).data()

        let expected = """
            {
              "document" : "abc",
              "formatVersion" : 1,
              "picks" : [
                {
                  "defaultScenario" : "scn-gold",
                  "delayMillis" : 500,
                  "responseMode" : "static",
                  "service" : "svc-Customers"
                },
                {
                  "delayMillis" : 40,
                  "service" : "svc-Orders"
                }
              ]
            }

            """
        #expect(String(bytes: written, encoding: .utf8) == expected)
    }

    @Test func equalPicksForTheSameFingerprintGiveTheSameBytes() throws {
        var inAnotherOrder = Picks()
        inAnotherOrder.add(PickedSettings(delayMillis: 40), for: orders)
        inAnotherOrder.add(PickedSettings(delayMillis: 500), for: customers)
        inAnotherOrder.add(PickedSettings(responseMode: .static), for: customers)
        inAnotherOrder.add(PickedSettings(defaultScenarioID: gold), for: customers)
        #expect(inAnotherOrder == picks)

        let first = try PickRecord(fingerprint: "abc", picks: picks).data()
        let second = try PickRecord(fingerprint: "abc", picks: inAnotherOrder).data()

        #expect(first == second)
        #expect(try PickRecord(fingerprint: "abd", picks: picks).data() != first)
    }

    @Test func theEntriesAreInTheOrderOfTheIdentifiersOfTheirServices() throws {
        var picks = Picks()
        for name in ["svc-c", "svc-a", "svc-b"] {
            picks.add(PickedSettings(delayMillis: 1), for: try .named(name))
        }

        let text = try #require(String(bytes: PickRecord(fingerprint: "abc", picks: picks).data(), encoding: .utf8))

        let places = try ["svc-a", "svc-b", "svc-c"].map { try #require(text.range(of: $0)).lowerBound }
        #expect(places == places.sorted())
    }

    @Test func aSettingThatWasNotPickedIsLeftOut() throws {
        var picks = Picks()
        picks.add(PickedSettings(responseMode: .proxy), for: customers)

        let text = try #require(String(bytes: PickRecord(fingerprint: "abc", picks: picks).data(), encoding: .utf8))

        #expect(text.contains(#""responseMode" : "proxy""#))
        #expect(text.contains("defaultScenario") == false)
        #expect(text.contains("delayMillis") == false)
    }

    @Test func aRecordWithoutPicksIsReadAsNoPicks() throws {
        let read = try #require(record(#"{"formatVersion": 1, "document": "abc", "picks": []}"#))

        #expect(read.picks.isEmpty)
        #expect(read.fingerprint == "abc")
        #expect(try PickRecord(data: PickRecord(fingerprint: "abc", picks: Picks()).data()) == read)
    }

    @Test func bytesThatEndInTheMiddleGiveNothing() throws {
        let written = try PickRecord(fingerprint: "abc", picks: picks).data()

        #expect(PickRecord(data: written.prefix(written.count / 2)) == nil)
        #expect(PickRecord(data: written.dropLast(3)) == nil)
    }

    @Test func bytesThatAreNoJSONGiveNothing() {
        #expect(record("picks: none") == nil)
        #expect(record("") == nil)
        #expect(PickRecord(data: Data([0xFF, 0xFE, 0x00])) == nil)
    }

    @Test func jsonThatIsNoObjectGivesNothing() {
        #expect(record("[]") == nil)
        #expect(record("1") == nil)
        #expect(record(#""abc""#) == nil)
    }

    @Test func aRecordOfAnotherFormatVersionGivesNothing() {
        #expect(record(#"{"formatVersion": 2, "document": "abc", "picks": []}"#) == nil)
        #expect(record(#"{"formatVersion": 0, "document": "abc", "picks": []}"#) == nil)
        #expect(record(#"{"formatVersion": "1", "document": "abc", "picks": []}"#) == nil)
    }

    @Test func aRecordThatLacksAMemberGivesNothing() {
        #expect(record(#"{"document": "abc", "picks": []}"#) == nil)
        #expect(record(#"{"formatVersion": 1, "picks": []}"#) == nil)
        #expect(record(#"{"formatVersion": 1, "document": "abc"}"#) == nil)
        #expect(record(#"{"formatVersion": 1, "document": "abc", "picks": [{"delayMillis": 500}]}"#) == nil)
    }

    @Test func aRecordWithAValueThatNoPickCanHaveGivesNothing() {
        let entries = [
            #"{"service": "svc-a", "responseMode": "sometimes"}"#,
            #"{"service": "svc-a", "delayMillis": "long"}"#,
            #"{"service": " ", "delayMillis": 500}"#,
            #"{"service": "svc-a", "defaultScenario": ""}"#
        ]

        for entry in entries {
            #expect(record(#"{"formatVersion": 1, "document": "abc", "picks": [\#(entry)]}"#) == nil)
        }
    }

    @Test func aRecordOfAnotherDocumentIsReadWithItsFingerprint() throws {
        let read = try #require(record(#"{"formatVersion": 1, "document": "other", "picks": [{"service": "svc-a", "delayMillis": 7}]}"#))

        #expect(read.fingerprint == "other")
        #expect(try read.picks.settings == [.named("svc-a"): PickedSettings(delayMillis: 7)])
    }
}
