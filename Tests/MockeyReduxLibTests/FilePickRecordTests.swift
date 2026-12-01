import Foundation
import MockeyReduxLib
import Testing

/// The scenarios of the specification `definition-storage` that are about the file of the record of picks: a
/// storage that keeps a file keeps the record in a second file beside the file of the definitions document.
struct FilePickRecordTests {
    private let directory: TemporaryDirectory
    private let record = Data("a record of picks".utf8)

    private var storage: FileDefinitionStorage {
        FileDefinitionStorage(fileURL: directory.file())
    }

    init() throws {
        directory = try TemporaryDirectory()
    }

    @Test func theFileOfTheRecordLiesBesideTheFileOfTheDocumentWithPicksInFrontOfTheExtension() {
        let storage = FileDefinitionStorage(fileURL: directory.file("Mockey/definitions.json"))

        #expect(storage.pickRecordURL.path == directory.file("Mockey/definitions.picks.json").path)
        #expect(storage.pickRecordURL.deletingLastPathComponent().path == storage.fileURL.deletingLastPathComponent().path)
        #expect(storage.pickRecordURL.isFileURL)
    }

    @Test func aNameWithoutAnExtensionGetsPicksAtItsEnd() {
        let storage = FileDefinitionStorage(fileURL: directory.file("definitions"))

        #expect(storage.pickRecordURL.path == directory.file("definitions.picks").path)
    }

    @Test func aNameWithSeveralDotsKeepsItsLastPartAsTheExtension() {
        let storage = FileDefinitionStorage(fileURL: directory.file("mockey.definitions.json"))

        #expect(storage.pickRecordURL.lastPathComponent == "mockey.definitions.picks.json")
    }

    @Test func aRecordFileThatDoesNotExistGivesNoRecordAndNothingIsCreated() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file("missing/definitions.json"))

        #expect(try storage.loadPickRecord() == nil)
        #expect(directory.holds("missing/definitions.picks.json") == false)
        #expect(directory.holds("missing") == false)
    }

    @Test func aSavedRecordIsGivenBack() throws {
        try storage.savePickRecord(record)

        #expect(try storage.loadPickRecord() == record)
        #expect(try Data(contentsOf: storage.pickRecordURL) == record)
        #expect(directory.holds("definitions.picks.json"))
    }

    @Test func aRecordIsKeptAsTheBytesThatWereGiven() throws {
        let bytes = Data([0x00, 0xFF, 0x0A, 0x7B])

        try storage.savePickRecord(bytes)

        #expect(try storage.loadPickRecord() == bytes)
    }

    @Test func aStorageForTheSameFileLoadsTheRecordThatWasSavedLast() throws {
        try storage.savePickRecord(Data("an earlier record".utf8))
        try storage.savePickRecord(record)

        #expect(try FileDefinitionStorage(fileURL: directory.file()).loadPickRecord() == record)
    }

    @Test func aSaveOfARecordCreatesTheDirectoryOfTheFile() throws {
        let storage = FileDefinitionStorage(fileURL: directory.file("nested/deeper/definitions.json"))

        try storage.savePickRecord(record)

        #expect(directory.holds("nested/deeper/definitions.picks.json"))
        #expect(directory.holds("nested/deeper/definitions.json") == false)
        #expect(try storage.loadPickRecord() == record)
    }

    @Test func noRecordRemovesTheFile() throws {
        try storage.savePickRecord(record)

        try storage.savePickRecord(nil)

        #expect(directory.holds("definitions.picks.json") == false)
        #expect(try storage.loadPickRecord() == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path).isEmpty)
    }

    @Test func removingARecordThatDoesNotExistSucceedsAndCreatesNothing() throws {
        let missing = FileDefinitionStorage(fileURL: directory.file("missing/definitions.json"))

        try storage.savePickRecord(nil)
        try missing.savePickRecord(nil)

        #expect(directory.holds("missing") == false)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path).isEmpty)
    }

    @Test func aRecordThatCannotBeReadFailsWithItsFile() throws {
        let file = storage.pickRecordURL
        try FileManager.default.createDirectory(at: file, withIntermediateDirectories: true)

        let failure = try #require(throws: StorageFailure.self) {
            try storage.loadPickRecord()
        }

        #expect(failure.file?.path == file.path)
        #expect(failure.fault == nil)
        #expect(failure.message.contains(file.path))
    }

    @Test func aRecordThatCannotBeWrittenFailsWithItsFileAndLeavesNothingBehind() throws {
        try Data("in the way".utf8).write(to: directory.file("blocked"))
        let storage = FileDefinitionStorage(fileURL: directory.file("blocked/definitions.json"))

        let failure = try #require(throws: StorageFailure.self) {
            try storage.savePickRecord(record)
        }

        #expect(failure.file?.path == storage.pickRecordURL.path)
        #expect(failure.message.contains(storage.pickRecordURL.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["blocked"])
    }

    @Test func savingAndRemovingARecordLeaveTheFileOfTheDocumentByteIdentical() throws {
        try storage.save(Sample.full())
        let document = try Data(contentsOf: storage.fileURL)

        try storage.savePickRecord(record)
        let besideARecord = try Data(contentsOf: storage.fileURL)
        try storage.savePickRecord(nil)

        #expect(besideARecord == document)
        #expect(try Data(contentsOf: storage.fileURL) == document)
        #expect(try storage.load() == Sample.full())
    }

    @Test func aSaveOfDefinitionsLeavesTheRecordAsItIs() throws {
        try storage.savePickRecord(record)

        try storage.save(Sample.small())

        #expect(try storage.loadPickRecord() == record)
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.url.path).sorted()
        #expect(files == ["definitions.json", "definitions.picks.json"])
    }

    @Test func aSaveReplacesTheFileOfTheRecordAndDoesNotWriteIntoIt() throws {
        try storage.savePickRecord(record)
        let handle = try FileHandle(forReadingFrom: storage.pickRecordURL)
        defer { try? handle.close() }
        let later = Data("a later record, which is longer than the earlier one".utf8)

        try storage.savePickRecord(later)

        #expect(try handle.readToEnd() == record)
        #expect(try storage.loadPickRecord() == later)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.url.path) == ["definitions.picks.json"])
    }
}
