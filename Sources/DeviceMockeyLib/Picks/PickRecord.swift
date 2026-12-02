import Foundation

/// The record of the picks of a definition store, as the storage of that store keeps it.
///
/// A record holds the picks and the fingerprint of the definitions that they were made for. A store uses a
/// record only for definitions with that fingerprint, so picks never count for another document.
///
/// As bytes, a record is a JSON text in UTF-8. The storage keeps those bytes and does not read them, so the
/// form of a record is known here alone.
struct PickRecord: Hashable, Sendable {
    /// The format version of the records that are written, and the only one that is read.
    static let formatVersion = 1

    /// The fingerprint of the definitions that the picks were made for.
    let fingerprint: String

    /// The picks.
    let picks: Picks

    /// Creates a record of the picks that were made for the definitions with the fingerprint.
    init(fingerprint: String, picks: Picks) {
        self.fingerprint = fingerprint
        self.picks = picks
    }

    /// Creates the record that the bytes are, or returns `nil` for bytes that are no record of the format
    /// version that is read.
    ///
    /// Nothing is thrown: bytes that end in the middle, bytes that are no JSON, a record of another format
    /// version, and a record that lacks a member all give `nil`. A record that cannot be read is no reason to
    /// keep a store from starting.
    init?(data: Data) {
        guard let form = try? JSONDecoder().decode(Form.self, from: data), form.formatVersion == Self.formatVersion else {
            return nil
        }
        var picks = Picks()
        for entry in form.picks {
            guard let service = ServiceID(rawValue: entry.service), let settings = entry.settings else {
                return nil
            }
            picks.add(settings, for: service)
        }
        self.init(fingerprint: form.document, picks: picks)
    }

    /// Returns the record as bytes: a JSON text in UTF-8 with sorted keys, indented, and with a line feed at
    /// its end, as a definitions document is written.
    ///
    /// The entries are in the order of the identifiers of their services, so equal picks for the same
    /// fingerprint always give the same bytes.
    ///
    /// - Throws: The error of the JSON encoder when it cannot write the record.
    func data() throws -> Data {
        let entries = picks.settings
            .map { Entry(service: $0.key, settings: $0.value) }
            .sorted { $0.service < $1.service }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let form = Form(formatVersion: Self.formatVersion, document: fingerprint, picks: entries)
        return try encoder.encode(form) + Data("\n".utf8)
    }
}

extension PickRecord {
    /// The members of a record as JSON.
    private struct Form: Codable {
        /// The format version of the record.
        let formatVersion: Int

        /// The fingerprint of the definitions that the picks were made for.
        let document: String

        /// The picks, one entry for each service.
        let picks: [Entry]
    }

    /// The picked settings of one service as JSON. A setting that was not picked is left out.
    private struct Entry: Codable {
        /// The identifier of the service.
        let service: String

        /// The identifier of the scenario that was picked as the default scenario of the service.
        let defaultScenario: String?

        /// The response mode that was picked.
        let responseMode: ResponseMode?

        /// The delay in milliseconds that was picked.
        let delayMillis: Int?

        /// Creates the entry of the picked settings of the service.
        init(service: ServiceID, settings: PickedSettings) {
            self.service = service.rawValue
            defaultScenario = settings.defaultScenarioID?.rawValue
            responseMode = settings.responseMode
            delayMillis = settings.delayMillis
        }

        /// The settings that the entry states, or `nil` when it states a default scenario with a blank
        /// identifier, which no scenario has.
        var settings: PickedSettings? {
            guard let defaultScenario else {
                return PickedSettings(responseMode: responseMode, delayMillis: delayMillis)
            }
            guard let scenario = ScenarioID(rawValue: defaultScenario) else {
                return nil
            }
            return PickedSettings(defaultScenarioID: scenario, responseMode: responseMode, delayMillis: delayMillis)
        }
    }
}
