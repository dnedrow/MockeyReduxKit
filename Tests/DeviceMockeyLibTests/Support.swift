import DeviceMockeyLib
import Foundation
import Testing

extension Identifier {
    /// Returns the identifier with the given text, which a test knows not to be blank.
    static func named(_ text: String) throws -> Identifier {
        try #require(Identifier(rawValue: text))
    }
}

extension NonBlankText {
    /// Returns the given text, which a test knows not to be blank.
    static func holding(_ text: String) throws -> NonBlankText {
        try #require(NonBlankText(rawValue: text))
    }
}

/// A directory of its own for one test, which is removed when the test is over.
final class TemporaryDirectory: Sendable {
    /// The directory, which exists and is empty at first.
    let url: URL

    init() throws {
        let name = "DeviceMockeyLibTests-\(UUID().uuidString)"
        url = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    /// Returns the place of a file with the given path below the directory. Nothing is created.
    func file(_ path: String = "definitions.json") -> URL {
        url.appendingPathComponent(path)
    }

    /// Returns whether there is a file or a directory at the given path below the directory.
    func holds(_ path: String) -> Bool {
        FileManager.default.fileExists(atPath: file(path).path)
    }
}

extension URL {
    /// Returns the URL that the text is, which a test knows to be one.
    static func of(_ text: String) throws -> URL {
        try #require(URL(string: text))
    }
}

extension MockRequest {
    /// Returns a request for the URL that the text is, with the text of a body in UTF-8.
    static func to(
        _ url: String,
        method: String = "GET",
        headers: [Header] = [],
        body: String = ""
    ) throws -> MockRequest {
        try MockRequest(url: .of(url), method: method, headers: headers, body: Data(body.utf8))
    }
}
