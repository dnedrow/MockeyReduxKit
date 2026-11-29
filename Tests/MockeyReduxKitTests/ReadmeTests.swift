import Foundation
import MockeyReduxKit
import Testing

/// The code of `README.md`, so that it compiles and does what the README says. When one of the two changes,
/// the other has to follow.
struct ReadmeTests {
    private let directory: TemporaryDirectory
    private let exportedFile: URL

    private var storageFile: URL {
        directory.file("Mockey/definitions.json")
    }

    init() throws {
        directory = try TemporaryDirectory()
        exportedFile = directory.file("definitions.json")
        try Fixture.small.data.write(to: exportedFile)
    }

    @Test func importingADefinitionsDocument() async throws {
        // The app chooses the file in which the definitions are kept.
        let storage = FileDefinitionStorage(fileURL: storageFile)
        let store = try DefinitionStore(storage: storage)

        // Take in the document that a Mockey Redux server exported.
        let document = try Data(contentsOf: exportedFile)
        let imported = try await store.importDocument(document)

        // Read the current definitions, at any time and from any task.
        let current = await store.definitions

        for service in current.services {
            print(service.name, service.mockURL, service.scenarios.map(\.name))
        }

        #expect(try imported == Sample.small())
        #expect(current == imported)
        #expect(try FileDefinitionStorage(fileURL: storageFile).load() == Sample.small())
    }

    @Test func aDocumentThatIsRefused() async throws {
        let store = try DefinitionStore(storage: InMemoryDefinitionStorage(Sample.small()))
        let document = Data.newerFormat

        do {
            try await store.importDocument(document)
        } catch let fault as DocumentFault {
            // The document was refused. The fault says what is wrong with it.
            print(fault)
        } catch let failure as StorageFailure {
            // The definitions could not be saved. The failure says why.
            print(failure)
        }

        #expect(try await store.definitions == Sample.small())
    }

    @Test func theFaultThatTheReadmeShows() throws {
        let scenarios = #"{"id": "a", "name": "A"}, {"id": "b", "name": "B"}, {"id": "c", "name": "C", "weight": 1}"#

        let fault = try refusal(of: Document.withService(#""scenarios": [\#(scenarios)]"#))

        let shown = """
            The document has the member 'services[0].scenarios[2].weight', \
            which a definitions document does not have.
            """
        #expect(fault.description == shown)
    }

    @Test func aStoreWithoutAStorage() async throws {
        let store = try DefinitionStore()

        #expect(await store.definitions == Definitions.empty)
    }
}
