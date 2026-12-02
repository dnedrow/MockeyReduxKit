import Foundation

/// A group of rules of a rule set, which says what of a request its rules evaluate. The raw value is the
/// name of the member that holds the rules of the group in the JSON text of a rule set.
enum RuleGroup: String, CaseIterable {
    /// The query parameters and the form fields of the request.
    case parameters

    /// The headers of the request.
    case headers

    /// The body of the request.
    case body

    /// The URL of the request as it is written, without its query string.
    case url

    /// Whether each rule of the group names the parameter or the header that it evaluates.
    var isKeyed: Bool {
        self == .parameters || self == .headers
    }
}

/// How a rule evaluates its values. The raw value is the text that names the type in a rule.
enum RuleType: String, CaseIterable {
    /// A value must contain the argument of the rule.
    case stringRequired = "string_required"

    /// The argument of the rule, which is a regular expression, must be found in a value.
    case regexRequired = "regex_required"

    /// As `regexRequired`, unless there is no value at all.
    case regexOptional = "regex_optional"

    /// Whether the argument of a rule of this type is a regular expression.
    var usesExpression: Bool {
        self != .stringRequired
    }

    /// Creates the type that the text names, in any letter case, or returns `nil` when it names none.
    init?(named text: String) {
        guard let type = Self.allCases.first(where: { $0.rawValue.equalsIgnoringCase(text) }) else {
            return nil
        }
        self = type
    }
}

/// One rule of a rule set.
struct Rule: Equatable {
    /// The group of the rule, which says what of a request the rule evaluates.
    let group: RuleGroup

    /// The name of the parameter or the header whose values the rule evaluates, and `nil` for a rule of a
    /// group that is not keyed.
    let key: String?

    /// How the rule evaluates its values.
    let type: RuleType

    /// What the type of the rule looks for: a text or a regular expression.
    let argument: String

    /// What the author of the rule says about it.
    let description: String?

    /// The regular expression that the argument is, for a rule of a type that takes one.
    let expression: NSRegularExpression?

    /// Creates a rule.
    ///
    /// - Throws: The error of `NSRegularExpression` when the rule is of a type that takes a regular
    ///   expression and its argument is none.
    init(group: RuleGroup, key: String?, type: RuleType, argument: String, description: String? = nil) throws {
        self.group = group
        self.key = group.isKeyed ? key : nil
        self.type = type
        self.argument = argument
        self.description = description
        expression = try type.usesExpression ? NSRegularExpression(pattern: argument) : nil
    }

    /// Returns whether the two rules say the same. The expression has no say: it is the argument, compiled.
    static func == (lhs: Rule, rhs: Rule) -> Bool {
        lhs.group == rhs.group && lhs.key == rhs.key && lhs.type == rhs.type && lhs.argument == rhs.argument
            && lhs.description == rhs.description
    }
}

/// A well-formed rule set.
struct RuleSet: Equatable {
    /// The JSON text that the rule set was read from, exactly as it was written.
    let source: String

    /// The rules: group by group in the order `parameters`, `headers`, `body`, and `url`, and in the order of
    /// the text within a group.
    let rules: [Rule]
}

/// What reading the text of a rule set gave.
enum RuleSetReading: Equatable {
    /// The text is a well-formed rule set.
    case wellFormed(RuleSet)

    /// The text is not a well-formed rule set. Each of the problems is a sentence that names one fault.
    case notWellFormed(problems: [String])
}

extension RuleSetReading {
    /// Reads the text as a rule set.
    ///
    /// A well-formed rule set is a JSON object. Each of its members is one of the groups `parameters`,
    /// `headers`, `body`, and `url`, and holds an array of rules. A rule is a JSON object with these members:
    ///
    /// - `value_rule_type`: one of `string_required`, `regex_required`, and `regex_optional`, in any letter
    ///   case.
    /// - `value_rule_arg`: what the type looks for. For the two regex types it must be a regular expression.
    /// - `key`: the name of a parameter or a header. A rule of `parameters` or `headers` must have it. A rule
    ///   of `body` or `url` can have it, where it means nothing.
    /// - `desc`: a description, which a rule need not have.
    ///
    /// The values of these members are texts. A whole number or a boolean stands for the text that it is
    /// written as, and a member that is `null` counts as absent. Any other member of a rule means nothing.
    ///
    /// Every fault of the text is reported, not only the first one. A text that is not JSON has one fault.
    init(_ source: String) {
        let json: Any
        do {
            json = try JSONSerialization.jsonObject(with: Data(source.utf8), options: [.fragmentsAllowed])
        } catch {
            let reason = (error as NSError).userInfo[NSDebugDescriptionErrorKey] as? String
            self = .notWellFormed(problems: ["The rule set is not valid JSON: \(reason ?? String(describing: error))"])
            return
        }
        guard let members = json as? [String: Any] else {
            self = .notWellFormed(problems: ["The rule set is not a JSON object."])
            return
        }
        var problems = members.keys.filter { RuleGroup(rawValue: $0) == nil }.sorted().map { name in
            "The rule set has the member '\(name)', which is no group of rules. The groups are \(Self.groups)."
        }
        var rules = [Rule]()
        for group in RuleGroup.allCases {
            guard let value = members[group.rawValue] else {
                continue
            }
            guard let entries = value as? [Any] else {
                problems.append("The group '\(group.rawValue)' is not an array of rules.")
                continue
            }
            for (index, entry) in entries.enumerated() {
                let reader = RuleReader(group: group, number: index + 1)
                if let rule = reader.rule(of: entry, problems: &problems) {
                    rules.append(rule)
                }
            }
        }
        let ruleSet = RuleSet(source: source, rules: rules)
        self = problems.isEmpty ? .wellFormed(ruleSet) : .notWellFormed(problems: problems)
    }

    /// The rule set when the text is well formed, and `nil` when it is not.
    var ruleSet: RuleSet? {
        if case .wellFormed(let ruleSet) = self {
            ruleSet
        } else {
            nil
        }
    }

    /// The names of the groups as a sentence lists them, each in quotes.
    private static let groups = quoted(RuleGroup.allCases.map(\.rawValue))

    /// Returns the names as they are listed in a sentence, each in quotes.
    fileprivate static func quoted(_ names: [String]) -> String {
        names.dropLast().map { "'\($0)'" }.joined(separator: ", ") + ", and '\(names.last ?? "")'"
    }
}

/// Reads one rule of a group, and says what is wrong with it.
private struct RuleReader {
    private let group: RuleGroup

    /// What a problem calls the rule: its number in its group, counted from 1.
    private let place: String

    init(group: RuleGroup, number: Int) {
        self.group = group
        place = "Rule \(number) of the group '\(group.rawValue)'"
    }

    /// Returns the rule that the entry of a group is, or `nil` when it has a fault, which is added to the
    /// problems.
    func rule(of entry: Any, problems: inout [String]) -> Rule? {
        guard let members = entry as? [String: Any] else {
            problems.append("\(place) is not a JSON object.")
            return nil
        }
        let faultsBefore = problems.count
        let key = group.isKeyed ? text(Self.key, of: members, isRequired: true, problems: &problems) : nil
        let argument = text(Self.argument, of: members, isRequired: true, problems: &problems)
        let typeName = text(Self.type, of: members, isRequired: true, problems: &problems)
        let type = typeName.flatMap { name in
            let type = RuleType(named: name)
            if type == nil {
                problems.append("\(place) has the '\(Self.type)' '\(name)'. The types are \(Self.types).")
            }
            return type
        }
        let description = text(Self.description, of: members, isRequired: false, problems: &problems)
        guard problems.count == faultsBefore, let argument, let type else {
            return nil
        }
        do {
            return try Rule(group: group, key: key, type: type, argument: argument, description: description)
        } catch {
            problems.append("\(place) has the '\(Self.argument)' '\(argument)', which is not a regular expression.")
            return nil
        }
    }

    /// Returns the text of a member, or `nil` when the member is absent or is no text. A member that is an
    /// object or an array is a fault, and so is one that is absent although it is required.
    private func text(
        _ name: String,
        of members: [String: Any],
        isRequired: Bool,
        problems: inout [String]
    ) -> String? {
        switch members[name] {
        case nil, is NSNull:
            if isRequired {
                problems.append("\(place) has no '\(name)'.")
            }
            return nil
        case let text as String:
            return text
        case let number as NSNumber:
            return CFGetTypeID(number) == CFBooleanGetTypeID() ? String(number.boolValue) : number.stringValue
        default:
            problems.append("\(place) has a '\(name)' that is not a text.")
            return nil
        }
    }

    private static let key = "key"
    private static let description = "desc"
    private static let argument = "value_rule_arg"
    private static let type = "value_rule_type"

    /// The names of the rule types as a sentence lists them, each in quotes.
    private static let types = RuleSetReading.quoted(RuleType.allCases.map(\.rawValue))
}
