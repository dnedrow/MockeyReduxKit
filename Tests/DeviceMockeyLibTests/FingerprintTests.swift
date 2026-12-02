@testable import DeviceMockeyLib
import Foundation
import Testing

/// The fingerprint of definitions, which ties the record of picks to the definitions that its picks were
/// made for.
struct FingerprintTests {
    @Test func equalDefinitionsGiveTheSameFingerprint() throws {
        #expect(try Sample.full().fingerprint() == Sample.full().fingerprint())
        #expect(try Sample.small().fingerprint() == Sample.small().fingerprint())
    }

    @Test func definitionsThatDifferInOneSettingOfOneServiceGiveAnotherFingerprint() throws {
        let stated = try Planned.services()
        let delayed = try Definitions(services: [Planned.customers(delay: 251), Planned.orders(), Planned.billing()])
        let switched = try Definitions(services: [Planned.customers(mode: .static), Planned.orders(), Planned.billing()])
        let designated = try Definitions(
            services: [Planned.customers(defaultScenario: "gold"), Planned.orders(), Planned.billing()]
        )

        let fingerprints = try [stated, delayed, switched, designated].map { try $0.fingerprint() }

        #expect(Set(fingerprints).count == 4)
    }

    @Test func differentDefinitionsGiveDifferentFingerprints() throws {
        let fingerprints = try [Definitions.empty, Sample.small(), Sample.full()].map { try $0.fingerprint() }

        #expect(Set(fingerprints).count == 3)
    }

    @Test func theDefinitionsOfTheFullDocumentHaveOneFingerprintWhereverTheyAreReadFrom() throws {
        let fromTheFixture = try DefinitionsDocument.definitions(from: Fixture.full.data)
        let written = try DefinitionsDocument.data(for: fromTheFixture)
        let fromWhatWasWritten = try DefinitionsDocument.definitions(from: written)

        #expect(try fromTheFixture.fingerprint() == fromWhatWasWritten.fingerprint())
        #expect(try fromTheFixture.fingerprint() == Sample.full().fingerprint())
    }

    @Test func theFingerprintIsTakenBeforeADefaultPlanIsApplied() throws {
        let stated = try Sample.full()
        let applied = stated.applyingDefaultPlan().definitions
        #expect(applied != stated)

        #expect(try applied.fingerprint() != stated.fingerprint())
    }

    @Test func aFingerprintIsADigestOfSixtyFourHexadecimalDigitsInLowerCase() throws {
        let fingerprint = try Sample.full().fingerprint()

        #expect(fingerprint.count == 64)
        #expect(fingerprint.allSatisfy { "0123456789abcdef".contains($0) })
    }

    @Test func theFingerprintIsTheSHA256DigestOfTheDocumentThatIsWrittenForTheDefinitions() throws {
        let document = try DefinitionsDocument.data(for: .empty)

        #expect(document == Data("{\n  \"formatVersion\" : 1\n}\n".utf8))
        #expect(try Definitions.empty.fingerprint() == "b5cda7ed5a39483dcc20586501f49d096a41e347eea03e88f680cf47e52c2891")
    }
}
