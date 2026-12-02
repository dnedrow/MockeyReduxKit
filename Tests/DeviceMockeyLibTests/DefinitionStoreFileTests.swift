import DeviceMockeyLib
import Foundation
import Testing

/// The scenarios of the specification `definition-storage` in which a store keeps its definitions in a file.
struct DefinitionStoreFileTests {
    private let directory: TemporaryDirectory

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
    }

    @Test func anImportThatReportsSuccessIsInTheFile() async throws {
        let store = try DefinitionStore(storage: storage)

        try await store.importDocument(Fixture.full.data)

        #expect(try storage.load() == Sample.full())
    }

    @Test func theFileIsADefinitionsDocumentWithTheDefinitionsOfTheImportedDocument() async throws {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Fixture.full.data)

        let read = try DefinitionsDocument.definitions(from: Data(contentsOf: directory.file()))

        #expect(try read == DefinitionsDocument.definitions(from: Fixture.full.data))
        #expect(try read == Sample.full())
    }

    @Test func anImportCreatesTheDirectoryOfTheFile() async throws {
        let nested = FileDefinitionStorage(fileURL: directory.file("Mockey/definitions.json"))
        let store = try DefinitionStore(storage: nested)

        try await store.importDocument(Fixture.small.data)

        #expect(directory.holds("Mockey/definitions.json"))
        #expect(try nested.load() == Sample.small())
    }

    @Test func aStoreThatIsCreatedAgainOnTheSameFileHasTheDefinitionsThatTheImportGave() async throws {
        let imported = try await DefinitionStore(storage: storage).importDocument(Fixture.full.data)

        let relaunched = try DefinitionStore(storage: storage)

        let current = await relaunched.definitions
        #expect(current == imported)
        #expect(try current == Sample.fullWithDefaultPlanApplied())
        #expect(try current.services.map(\.id) == Sample.full().services.map(\.id))
    }

    @Test func aStoreWithoutADefaultPlanThatIsCreatedAgainHasTheDefinitionsOfTheDocument() async throws {
        try await DefinitionStore(storage: storage).importDocument(Fixture.small.data)

        let relaunched = try DefinitionStore(storage: storage)

        #expect(try await relaunched.definitions == Sample.small())
    }

    @Test func anImportReplacesTheFileWithTheNewDocumentAndDoesNotWriteIntoIt() async throws {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Fixture.small.data)
        let earlier = try Data(contentsOf: directory.file())
        let reader = try FileHandle(forReadingFrom: directory.file())
        defer { try? reader.close() }

        try await store.importDocument(Fixture.full.data)

        #expect(try reader.readToEnd() == earlier)
        #expect(try DefinitionsDocument.definitions(from: earlier) == Sample.small())
        #expect(try DefinitionsDocument.definitions(from: Data(contentsOf: directory.file())) == Sample.full())
        #expect(try await DefinitionStore(storage: storage).definitions == Sample.fullWithDefaultPlanApplied())
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
    }

    @Test func theSameDocumentImportedTwiceLeavesTheFileByteIdentical() async throws {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Fixture.full.data)
        let afterTheFirstImport = try Data(contentsOf: directory.file())

        try await store.importDocument(Fixture.full.data)

        #expect(try Data(contentsOf: directory.file()) == afterTheFirstImport)
    }

    @Test func aRefusedDocumentLeavesTheDefinitionsAndTheFileAsTheyWere() async throws {
        let store = try DefinitionStore(storage: storage)
        try await store.importDocument(Fixture.small.data)
        let before = try Data(contentsOf: directory.file())

        let fault = await #expect(throws: DocumentFault.self) {
            try await store.importDocument(.newerFormat)
        }

        #expect(fault?.description.contains("format version 2") == true)
        #expect(try await store.definitions == Sample.small())
        #expect(try Data(contentsOf: directory.file()) == before)
    }

    @Test func aStoreOnAFileThatDoesNotExistStartsWithoutDefinitionsAndCreatesNothing() async throws {
        let missing = FileDefinitionStorage(fileURL: directory.file("missing/definitions.json"))

        let store = try DefinitionStore(storage: missing)

        #expect(await store.definitions == Definitions.empty)
        #expect(directory.holds("missing") == false)
    }

    @Test func aStoreIsNotCreatedOnAFileThatIsNoDefinitionsDocument() throws {
        let cutOff = #"{"services": [{"id": "svc-1", "name": "Orders", "mockUrl": "orders", "scenarios": [{"id": "scn"#
        try Data(cutOff.utf8).write(to: directory.file())

        let failure = try #require(throws: StorageFailure.self) {
            try DefinitionStore(storage: storage)
        }

        #expect(failure.message.contains(directory.file().path))
        #expect(failure.message.contains("is not JSON"))
    }

    @Test func aStoreIsNotCreatedOnAFileOfANewerFormat() throws {
        try Data.newerFormat.write(to: directory.file())

        let failure = try #require(throws: StorageFailure.self) {
            try DefinitionStore(storage: storage)
        }

        #expect(failure.fault == .unsupportedFormatVersion(found: 2, supported: 1...1))
        #expect(failure.message.contains("format version 2"))
        #expect(failure.message.contains("format version 1 only"))
    }
}
