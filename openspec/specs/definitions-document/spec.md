# definitions-document Specification

## Purpose

Defines the definitions document, the JSON text in which Mockey Redux exports its definitions, as this package reads and writes it: its members and their default values, the format version, the documents that are refused, and the form in which definitions are written.

## Requirements

### Requirement: Reading a definitions document
The system SHALL read a definitions document into definitions. A definitions document is one JSON object in UTF-8 whose members are `formatVersion`, `services`, `plans`, `twists`, and `settings`. The definitions SHALL hold every service with its scenarios, every plan, every twist configuration, and every setting of the document, each with the identifier and the attributes that the document states.

#### Scenario: Document that Mockey Redux exported
- **GIVEN** the document that Mockey Redux 3.0 exports for two services, three scenarios, one plan, one twist configuration, and all four settings
- **WHEN** the document is read
- **THEN** the definitions hold those services, scenarios, plan, twist configuration, and settings, with the identifiers and the attributes that the document states

#### Scenario: Document with a byte order mark
- **WHEN** a document that begins with a UTF-8 byte order mark is read
- **THEN** the definitions are those of the same document without the mark

### Requirement: Order is kept
The system SHALL keep the order in which a document lists its services, plans, and twist configurations, the scenarios and the real URLs of a service, the headers of a scenario, the items of a plan, and the pairs of a twist configuration. A list of headers SHALL keep a name that it holds more than once.

#### Scenario: Scenarios in the order of the document
- **GIVEN** a document whose service `Customers` lists the scenarios `gold customer`, `by rules`, and `error` in that order
- **WHEN** the document is read
- **THEN** the service has those three scenarios in that order

#### Scenario: Header that occurs twice
- **GIVEN** a document with a scenario whose headers are `Set-Cookie: a=1`, `Content-Type: application/json`, and `Set-Cookie: b=2`, in that order
- **WHEN** the document is read
- **THEN** the scenario has those three headers in that order

### Requirement: Omitted members have their default values
A member that a document leaves out SHALL have its default value in the definitions. A document that leaves out `services`, `plans`, or `twists` SHALL give definitions without any of that kind, and a document that leaves out `settings` SHALL give definitions in which no setting is set.

#### Scenario: Export of a server without definitions
- **WHEN** the document `{"formatVersion": 1}` is read
- **THEN** the definitions have no services, no plans, and no twist configurations, and no setting is set

#### Scenario: Service with only its required members
- **WHEN** a document with the service `{"id": "svc-orders", "name": "Orders", "mockUrl": "orders"}` is read
- **THEN** the service has no description, no real URLs, the default real URL index 0, the response mode proxy, a delay of 0, no tags, no scenarios, no default scenario, no error scenario, no request rules, no inspector name, no response schema, and both enabled flags off

#### Scenario: Scenario with only its required members
- **WHEN** a document with the scenario `{"id": "scn-error", "name": "error"}` is read
- **THEN** the scenario has an empty response body, the status code 200, no headers, no match criterion, no method restriction, a delay of 0, and no tags

#### Scenario: Plan, twist configuration, and outbound proxy with only their required members
- **WHEN** a document is read with a plan that states only `id`, `name`, and one item with only `serviceName`, a twist configuration that states only `id` and `name`, and an outbound proxy that states only `url`
- **THEN** the plan has no description and no tags, its item has no scenario name, the response mode proxy, and a delay of 0, the twist configuration has no pairs, and the outbound proxy is not enabled

### Requirement: Required members
The system SHALL refuse a document in which a definition lacks a member that it must state: `id`, `name`, and `mockUrl` of a service; `id` and `name` of a scenario, a plan, and a twist configuration; `serviceName` of a plan item; `name` and `value` of a header; `origination` and `destination` of a twist pair; `url` of an outbound proxy; `serviceId` and `scenarioId` of a universal error scenario. It SHALL refuse a document with an identifier that is blank.

#### Scenario: Service without an identifier
- **WHEN** the document `{"services": [{"name": "Orders", "mockUrl": "orders"}]}` is read
- **THEN** the document is refused, and the fault names the missing member `id`

#### Scenario: Blank identifier
- **WHEN** a document with a scenario whose `id` is `" "` is read
- **THEN** the document is refused

### Requirement: Unknown members are refused
The system SHALL refuse a document that has a member which the document format does not define, at any depth, and the fault SHALL name that member. The system SHALL NOT read such a document without the member.

#### Scenario: Unknown member of the document
- **WHEN** the document `{"services": [], "history": []}` is read
- **THEN** the document is refused, and the fault names the member `history`

#### Scenario: Unknown member of a scenario
- **WHEN** a document with a scenario that has the member `weight` is read
- **THEN** the document is refused, and the fault names the member `weight`

#### Scenario: Credentials of the outbound proxy
- **WHEN** a document whose outbound proxy has the member `credentials` is read
- **THEN** the document is refused, because a definitions document never holds credentials

### Requirement: Format version
A document that states no `formatVersion` SHALL count as a document of format version 1. The system SHALL refuse a document whose format version is not a whole number of at least 1, and a document whose format version is newer than the versions that it reads. For a newer version, the fault SHALL state the version that it found and the versions that it reads.

#### Scenario: Document without a format version
- **WHEN** the document `{"services": [{"id": "svc-orders", "name": "Orders", "mockUrl": "orders"}]}` is read
- **THEN** the definitions hold the service `Orders`

#### Scenario: Document of a newer format
- **WHEN** the document `{"formatVersion": 2, "services": []}` is read
- **THEN** the document is refused, and the fault states that it found the format version 2 and that the format version 1 is read

#### Scenario: Format version that is no whole number above 0
- **WHEN** a document is read whose `formatVersion` is `0`, `1.5`, or the text `"1"`
- **THEN** the document is refused

### Requirement: Response modes
The response mode of a service and of a plan item SHALL be one of `proxy`, `static`, and `dynamic`, in lower case. The system SHALL refuse a document that states another response mode.

#### Scenario: Dynamic mode
- **WHEN** a document with a service whose `responseMode` is `dynamic` is read
- **THEN** the service has the response mode dynamic

#### Scenario: Response mode in another letter case
- **WHEN** a document with a service whose `responseMode` is `Static` is read
- **THEN** the document is refused

### Requirement: Match criteria
The match criterion of a scenario SHALL be an object whose member `type` is `none`, `text`, or `rules`. A criterion of the type `text` SHALL state the member `text`, which is not blank, and a criterion of the type `rules` SHALL state the member `source`. The system SHALL refuse a document with a criterion of another type, a criterion that lacks its member, or a text criterion that is blank.

#### Scenario: Text criterion
- **WHEN** a document with a scenario whose `matchCriterion` is `{"type": "text", "text": "ABC123"}` is read
- **THEN** the scenario has the text criterion `ABC123`

#### Scenario: Rule-set criterion
- **WHEN** a document with a scenario whose `matchCriterion` is `{"type": "rules", "source": "{\"url\":[]}"}` is read
- **THEN** the scenario has a rule-set criterion with the source `{"url":[]}`

#### Scenario: Blank text criterion
- **WHEN** a document with a scenario whose `matchCriterion` is `{"type": "text", "text": " "}` is read
- **THEN** the document is refused

#### Scenario: Criterion of an unknown type
- **WHEN** a document with a scenario whose `matchCriterion` is `{"type": "regex", "text": "A.C"}` is read
- **THEN** the document is refused

### Requirement: Rule sets and schemas are kept as text
The system SHALL keep the request rules of a service, the response schema of a service, and the source of a rule-set criterion as the texts that the document states, character for character. It SHALL NOT refuse a document because one of these texts is no well-formed rule set, no schema, or no JSON.

#### Scenario: Rule set that is not well formed
- **WHEN** a document with a scenario whose rule-set criterion has the source `not a rule set` is read
- **THEN** the document is read, and the criterion has the source `not a rule set`

#### Scenario: Whitespace of request rules
- **WHEN** a document with a service whose `requestRules` is the text `{ "headers": [ ] }` is read
- **THEN** the request rules of the service are the text `{ "headers": [ ] }`

### Requirement: Tag normalization
The tags of services, scenarios, and plans SHALL be read in lower case, split on whitespace into single tags, without duplicates, and in alphabetical order.

#### Scenario: Mixed letter case, several tags in one text, and duplicates
- **WHEN** a document with a service whose `tags` are `["Regression  smoke", "REGRESSION"]` is read
- **THEN** the tags of the service are `regression` and `smoke`, in that order

### Requirement: References are kept as the document states them
The system SHALL keep the references of a document as the document states them: the default scenario and the error scenario of a service, the enabled twist configuration, the universal error scenario, the default plan, and the service and scenario names of plan items. It SHALL NOT refuse a document, drop a reference, or put another one in its place because the reference names nothing.

#### Scenario: Default scenario that the service does not have
- **WHEN** a document is read with a service whose `defaultScenarioId` is `scn-gone`, which none of its scenarios has
- **THEN** the document is read, and the default scenario of the service is `scn-gone`

#### Scenario: Plan item for a service that the document does not have
- **WHEN** a document is read with a plan whose item names the service `Billing`, which the document does not hold
- **THEN** the document is read, and the plan item names the service `Billing`

### Requirement: Half of a surrogate pair is refused
The system SHALL refuse a document in which a text holds half of a surrogate pair, which JSON can state as an escape such as `\ud83d`, and the fault SHALL say so. The system SHALL NOT put another character in its place. A complete surrogate pair SHALL be read as the character that it stands for.

#### Scenario: Response body with half of a pair
- **WHEN** a document with a scenario whose `responseBody` is `"\ud83d"` is read
- **THEN** the document is refused, and the fault says that a text holds half of a surrogate pair

#### Scenario: Complete pair
- **WHEN** a document with a scenario whose `responseBody` is `"\ud83d\ude00"` is read
- **THEN** the response body of the scenario is the one character U+1F600

### Requirement: A refused document is explained
When the system refuses a document, the fault SHALL say what is wrong: that the text is not JSON, that it is not a JSON object, which member is missing or unknown, which member holds a value that it cannot have, or which format version was found. A refusal SHALL give no definitions: the system SHALL NOT read a part of a document.

#### Scenario: Text that is not JSON
- **WHEN** the text `<mockservice/>` is read as a document
- **THEN** it is refused, and the fault says that the text is not JSON

#### Scenario: JSON that is no object
- **WHEN** the text `[]` is read as a document
- **THEN** it is refused, and the fault says that the document is not a JSON object

#### Scenario: Member with a value that it cannot have
- **WHEN** a document whose member `services` is the text `none` is read
- **THEN** it is refused, and the fault names the member `services`

#### Scenario: One fault in a long document
- **GIVEN** a document with ten services of which the last has no `mockUrl`
- **WHEN** the document is read
- **THEN** it is refused, and no definitions are given

### Requirement: Writing a definitions document
The system SHALL write definitions as a definitions document that states the `formatVersion` 1 and every member whose value differs from its default value, and no other member. Reading a document that the system wrote SHALL give definitions that equal the ones that were written.

#### Scenario: Definitions without content
- **WHEN** definitions without services, plans, twist configurations, and settings are written
- **THEN** the document is a JSON object with the single member `formatVersion`, which is 1

#### Scenario: Written and read back
- **GIVEN** definitions with every kind of definition, every attribute at a value other than its default, and every setting
- **WHEN** they are written and the document is read
- **THEN** the definitions that were read equal the ones that were written

#### Scenario: Same members as Mockey Redux writes
- **GIVEN** the definitions that were read from a document that Mockey Redux 3.0 exported
- **WHEN** they are written
- **THEN** the document is the same JSON value as the document of Mockey Redux: the same members with the same values, with lists in the same order

### Requirement: Equal definitions give the same text
Writing definitions that are equal SHALL always give the same text, byte for byte.

#### Scenario: Written twice
- **WHEN** the same definitions are written twice
- **THEN** both documents are the same bytes
