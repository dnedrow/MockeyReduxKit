import DeviceMockeyLib
import Foundation
import Testing

struct InMemoryDefinitionStorageTests {
    @Test func newInMemoryStorageHoldsNoDefinitions() {
        #expect(InMemoryDefinitionStorage().load() == Definitions.empty)
    }

    @Test func inMemoryStorageHoldsTheDefinitionsThatItWasCreatedWith() throws {
        let storage = try InMemoryDefinitionStorage(Sample.small())

        #expect(try storage.load() == Sample.small())
    }

    @Test func inMemoryStorageGivesBackWhatWasSavedLast() throws {
        var storage = InMemoryDefinitionStorage()

        try storage.save(Sample.full())
        try storage.save(Sample.small())

        #expect(try storage.load() == Sample.small())
    }

    @Test func inMemoryStorageServesWhereAnyStorageIsExpected() throws {
        var storage: any DefinitionStorage = InMemoryDefinitionStorage()

        try storage.save(Sample.full())

        #expect(try storage.load() == Sample.full())
    }

    @Test func newInMemoryStorageHoldsNoRecordOfPicks() throws {
        #expect(InMemoryDefinitionStorage().loadPickRecord() == nil)
        #expect(try InMemoryDefinitionStorage(Sample.small()).loadPickRecord() == nil)
    }

    @Test func inMemoryStorageGivesBackTheRecordThatItWasGivenLast() {
        var storage = InMemoryDefinitionStorage()

        storage.savePickRecord(Data("first".utf8))
        storage.savePickRecord(Data("second".utf8))

        #expect(storage.loadPickRecord() == Data("second".utf8))
    }

    @Test func inMemoryStorageHoldsNoRecordAfterItWasToldToKeepNone() {
        var storage = InMemoryDefinitionStorage()
        storage.savePickRecord(Data("record".utf8))

        storage.savePickRecord(nil)

        #expect(storage.loadPickRecord() == nil)
    }

    @Test func theRecordAndTheDefinitionsOfInMemoryStorageDoNotChangeEachOther() throws {
        var storage = try InMemoryDefinitionStorage(Sample.small())

        storage.savePickRecord(Data("record".utf8))
        try storage.save(Sample.full())
        let afterTheSave = storage.loadPickRecord()
        storage.savePickRecord(nil)

        #expect(afterTheSave == Data("record".utf8))
        #expect(try storage.load() == Sample.full())
    }

    @Test func inMemoryStorageKeepsARecordWhereAnyStorageIsExpected() throws {
        var storage: any DefinitionStorage = InMemoryDefinitionStorage()

        try storage.savePickRecord(Data("record".utf8))

        #expect(try storage.loadPickRecord() == Data("record".utf8))
    }
}

/// The scenarios of the specification `definition-storage` that are about the file that file storage keeps.
struct FileDefinitionStorageTests {
    private let directory: TemporaryDirectory

    init() throws {
        directory = try TemporaryDirectory()
    }

    @Test func fileStorageForAFileThatDoesNotExistHoldsNoDefinitionsAndCreatesNothing() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file("missing/definitions.json"))

        #expect(try storage.load() == Definitions.empty)
        #expect(directory.holds("missing/definitions.json") == false)
        #expect(directory.holds("missing") == false)
    }

    @Test func aFileThatIsNoDefinitionsDocumentFailsWithTheFileAndTheProblem() throws {
        let file = directory.file()
        let cutOff = #"{"services": [{"id": "svc-1", "name": "Orders", "mockUrl": "orders", "scenarios": [{"id": "scn"#
        try Data(cutOff.utf8).write(to: file)

        let failure = try #require(throws: StorageFailure.self) {
            try FileDefinitionStorage(fileURL: file).load()
        }

        #expect(failure.file == file)
        #expect(failure.fault?.isNotJSON == true)
        #expect(failure.message.contains(file.path))
        #expect(failure.message.contains("is not JSON"))
        #expect(failure.localizedDescription == failure.message)
    }

    @Test func aFileOfANewerFormatFailsWithTheVersionThatWasFoundAndTheVersionsThatAreRead() throws {
        let file = directory.file()
        try Data(#"{"formatVersion": 2}"#.utf8).write(to: file)

        let failure = try #require(throws: StorageFailure.self) {
            try FileDefinitionStorage(fileURL: file).load()
        }

        #expect(failure.fault == .unsupportedFormatVersion(found: 2, supported: 1...1))
        #expect(failure.message.contains(file.path))
        #expect(failure.message.contains("format version 2"))
        #expect(failure.message.contains("format version 1 only"))
    }

    @Test func aPathThatIsNoFileFailsWithThePath() throws {
        let failure = try #require(throws: StorageFailure.self) {
            try FileDefinitionStorage(fileURL: directory.url).load()
        }

        #expect(failure.file == directory.url)
        #expect(failure.fault == nil)
        #expect(failure.message.contains(directory.url.path))
    }

    @Test func aSaveCreatesTheDirectoryOfTheFile() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file("nested/deeper/definitions.json"))

        try storage.save(Sample.small())

        #expect(directory.holds("nested/deeper/definitions.json"))
        #expect(try storage.load() == Sample.small())
    }

    @Test func theFileIsADefinitionsDocumentAndNothingElse() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file())

        try storage.save(Sample.full())

        let bytes = try Data(contentsOf: storage.fileURL)
        #expect(try DefinitionsDocument.definitions(from: bytes) == Sample.full())
        #expect(try bytes == DefinitionsDocument.data(for: Sample.full()))
    }

    @Test func fileStorageForTheSameFileLoadsWhatWasSavedLast() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file())

        try storage.save(Sample.full())
        try storage.save(Sample.small())

        #expect(try FileDefinitionStorage(fileURL: directory.file()).load() == Sample.small())
    }

    @Test func aSaveOfTheDefinitionsThatTheFileHoldsLeavesTheFileByteIdentical() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file())
        try storage.save(Sample.full())
        let before = try Data(contentsOf: storage.fileURL)

        try storage.save(storage.load())

        #expect(try Data(contentsOf: storage.fileURL) == before)
    }

    @Test func aSaveThatCannotWriteFailsWithTheFileAndLeavesNothingBehind() throws {
        try Data("in the way".utf8).write(to: directory.file("blocked"))
        let storage = FileDefinitionStorage(fileURL: directory.file("blocked/definitions.json"))

        let failure = try #require(throws: StorageFailure.self) {
            try storage.save(Sample.small())
        }

        #expect(failure.file == storage.fileURL)
        #expect(failure.message.contains(storage.fileURL.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["blocked"])
    }

    @Test func aSaveReplacesTheFileAndDoesNotWriteIntoIt() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file())
        try storage.save(Sample.full())
        let old = try Data(contentsOf: storage.fileURL)
        let handle = try FileHandle(forReadingFrom: storage.fileURL)
        defer { try? handle.close() }

        try storage.save(Sample.small())

        #expect(try handle.readToEnd() == old)
        #expect(try Data(contentsOf: storage.fileURL) == DefinitionsDocument.data(for: Sample.small()))
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.json"])
    }
}
