/// A coding key for any name, with which a reader sees the members that a JSON object really has.
struct MemberName: CodingKey {
    let stringValue: String

    var intValue: Int? {
        nil
    }

    init(stringValue: String) {
        self.stringValue = stringValue
    }

    init?(intValue: Int) {
        nil
    }
}

/// Reads the members of one JSON object of a definitions document.
///
/// `Member` lists the members that the object can have. An object with any other member is refused, and a
/// member that the object leaves out can get a default value.
struct MemberReader<Member: CodingKey & CaseIterable> {
    private let container: KeyedDecodingContainer<Member>

    /// Opens the object that the decoder is at.
    ///
    /// - Parameters:
    ///   - decoder: The decoder, which is at a JSON object.
    ///   - members: The members that the object can have. Without them, these are all cases of `Member`.
    /// - Throws: `DocumentFault.unknownMember` when the object has another member.
    init(_ decoder: any Decoder, members: [Member] = Array(Member.allCases)) throws {
        let known = Set(members.map(\.stringValue))
        let present = try decoder.container(keyedBy: MemberName.self).allKeys
        if let unknown = present.map(\.stringValue).filter({ known.contains($0) == false }).min() {
            let path = decoder.codingPath + [MemberName(stringValue: unknown)]
            throw DocumentFault.unknownMember(path: path.memberPath)
        }
        container = try decoder.container(keyedBy: Member.self)
    }

    /// Returns the value of a member that the object must have.
    func required<Value: Decodable>(_ member: Member) throws -> Value {
        try container.decode(Value.self, forKey: member)
    }

    /// Returns the value of a member, or `nil` when the object leaves the member out.
    func optional<Value: Decodable>(_ member: Member) throws -> Value? {
        try container.decodeIfPresent(Value.self, forKey: member)
    }

    /// Returns the value of a member, or the default value when the object leaves the member out.
    func value<Value: Decodable>(_ member: Member, default defaultValue: Value) throws -> Value {
        try container.decodeIfPresent(Value.self, forKey: member) ?? defaultValue
    }
}

/// Writes the members of one JSON object of a definitions document.
struct MemberWriter<Member: CodingKey> {
    private var container: KeyedEncodingContainer<Member>

    /// Starts the object that the encoder is at.
    init(_ encoder: any Encoder) {
        container = encoder.container(keyedBy: Member.self)
    }

    /// Writes a member.
    mutating func write(_ value: some Encodable, as member: Member) throws {
        try container.encode(value, forKey: member)
    }

    /// Writes a member, unless it has its default value.
    mutating func write<Value: Encodable & Equatable>(
        _ value: Value,
        as member: Member,
        unless defaultValue: Value
    ) throws {
        if value != defaultValue {
            try container.encode(value, forKey: member)
        }
    }

    /// Writes a member, unless it has no value.
    mutating func writeIfPresent(_ value: (some Encodable)?, as member: Member) throws {
        try container.encodeIfPresent(value, forKey: member)
    }
}
