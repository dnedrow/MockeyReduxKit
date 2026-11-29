# rule-sets Specification

## Purpose

Defines the format of a rule set, which is a JSON text that says what a request must contain, and how a rule set is evaluated against a request. Dynamic mode uses rule sets as the match criteria of scenarios.

## Requirements

### Requirement: Rule set format
A well-formed rule set SHALL be a JSON object whose members are any of the groups `parameters`, `headers`, `body`, and `url`, each an array of rules. A rule SHALL be a JSON object with a `value_rule_type` of `string_required`, `regex_required`, or `regex_optional` (in any letter case), a `value_rule_arg`, and an optional `desc`. A rule in `parameters` or `headers` SHALL also have a `key`.

#### Scenario: Well-formed rule set
- **WHEN** a rule set has a `headers` rule with `key`, `value_rule_arg`, and `value_rule_type`, and a `url` rule with `value_rule_arg` and `value_rule_type`
- **THEN** the rule set is well formed

#### Scenario: Rule set without rules
- **WHEN** a rule set is the text `{}` or the text `{"parameters": [], "url": []}`
- **THEN** the rule set is well formed

#### Scenario: Header rule without a key
- **WHEN** a rule set has a `headers` rule with no `key`
- **THEN** the rule set is not well formed

#### Scenario: Unknown rule type
- **WHEN** a rule has the `value_rule_type` `number_required`
- **THEN** the rule set is not well formed

#### Scenario: Rule without an argument
- **WHEN** a `body` rule has a `value_rule_type` and no `value_rule_arg`
- **THEN** the rule set is not well formed

#### Scenario: Member that is no group
- **WHEN** a rule set has the member `cookies`
- **THEN** the rule set is not well formed

#### Scenario: Text that is not JSON
- **WHEN** a rule set is the text `not a rule set`, or a text in single quotes, or a JSON array
- **THEN** the rule set is not well formed

### Requirement: Texts of a rule
The values of `key`, `value_rule_arg`, `value_rule_type`, and `desc` SHALL be texts. A whole number or a boolean SHALL stand for the text that it is written as, and a member that is `null` SHALL count as absent. One of these members that is an object or an array SHALL make the rule set not well formed. Any other member of a rule SHALL mean nothing, and so SHALL the `key` of a rule in `body` or `url`, whatever its value is.

#### Scenario: Number as an argument
- **WHEN** a `parameters` rule has the `key` `7` and the `value_rule_arg` `44`, both written as numbers
- **THEN** the rule evaluates the parameter named `7` and looks for the text `44`

#### Scenario: Argument that is null
- **WHEN** a `body` rule has the `value_rule_arg` `null`
- **THEN** the rule set is not well formed

#### Scenario: Argument that is an object
- **WHEN** a `body` rule has a `value_rule_arg` that is a JSON object
- **THEN** the rule set is not well formed

#### Scenario: Other members and an empty argument
- **WHEN** a `headers` rule has the `key` `page_id`, an empty `value_rule_arg`, the `value_rule_type` `string_required`, and a member `comment`
- **THEN** the rule set is well formed

#### Scenario: Key of a body rule
- **WHEN** a `body` rule has a `key` that is a JSON object, a `value_rule_arg`, and a `value_rule_type`
- **THEN** the rule set is well formed, and the rule evaluates the body

### Requirement: Regular expressions must compile
A rule set that contains a `regex_required` or `regex_optional` rule whose `value_rule_arg` is not a valid regular expression SHALL NOT be well formed. A regular expression SHALL be an ICU regular expression, which is the kind that Apple's platforms read.

#### Scenario: Invalid expression
- **WHEN** a rule has the type `regex_required` and the `value_rule_arg` `([a-z`
- **THEN** the rule set is not well formed

#### Scenario: Argument of a string rule is no expression
- **WHEN** a rule has the type `string_required` and the `value_rule_arg` `([a-z`
- **THEN** the rule set is well formed

### Requirement: What each group evaluates
The system SHALL evaluate `parameters` rules against the parameters of the request, `headers` rules against every header of the request, `body` rules against the request body as text, and `url` rules against the URL of the request as it is written, without its query string and without a fragment. Twisting SHALL have no say in what a `url` rule evaluates.

#### Scenario: URL rule sees the URL of the request
- **GIVEN** a `url` rule of type `regex_required` with the argument `\b123\b`
- **WHEN** a request for `https://api.example.com/customer/123?page=2` is evaluated
- **THEN** the rule is satisfied

#### Scenario: URL rule does not see the query string
- **GIVEN** a `url` rule of type `string_required` with the argument `page=2`
- **WHEN** a request for `https://api.example.com/customer/123?page=2` is evaluated
- **THEN** the rule fails

#### Scenario: URL rule sees the URL as it is written
- **GIVEN** a `url` rule of type `string_required` with the argument `hello%20world`
- **WHEN** a request for `https://api.example.com/hello%20world` is evaluated
- **THEN** the rule is satisfied

#### Scenario: URL rule sees the URL before twisting
- **GIVEN** an enabled twist configuration with the pair `qa1` to `qa2`, and a `url` rule of type `string_required` with the argument `qa1`
- **WHEN** a request for `http://qa1.example.com/orders` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Header rule sees every header
- **GIVEN** a `headers` rule with the key `Cookie` of type `string_required` with the argument `session=`
- **WHEN** a request with the header `Cookie: session=abc` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Parameter rule sees form fields
- **GIVEN** a `parameters` rule with the key `ticker` of type `string_required` with the argument `goog`
- **WHEN** a request is evaluated whose body is a URL-encoded form that contains `ticker=GOOG`
- **THEN** the rule is satisfied

### Requirement: Parameters of a request
The parameters of a request SHALL be those of its query string, followed by the fields of its body when the `Content-Type` of the request has the media type `application/x-www-form-urlencoded`. Parameters are separated by `&`, and the first `=` of a parameter separates its name from its value. Names and values SHALL be decoded as form data: a `+` stands for a space, and a percent escape for a byte of UTF-8 text. A parameter without `=` SHALL have an empty value.

#### Scenario: Names and values are decoded
- **GIVEN** a `parameters` rule with the key `full name` of type `string_required` with the argument `jane doe`
- **WHEN** a request with the query string `full+name=jane%20doe` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Query string and form together
- **GIVEN** a `parameters` rule with the key `*` of type `string_required` with the argument `888`
- **WHEN** a request with the query string `a=1` is evaluated whose body is a URL-encoded form with the field `b=888`
- **THEN** the rule is satisfied

#### Scenario: Body that is no form
- **GIVEN** a `parameters` rule with the key `ticker` of type `string_required` with the argument `goog`
- **WHEN** a request with the `Content-Type` `text/plain` and the body `ticker=GOOG` is evaluated
- **THEN** the rule fails

#### Scenario: Parameter without an equals sign
- **GIVEN** a `parameters` rule with the key `debug` of type `string_required` with an empty argument
- **WHEN** a request with the query string `debug&page=2` is evaluated
- **THEN** the rule is satisfied

### Requirement: Request body as text
The system SHALL read the request body as text in the charset that the `Content-Type` of the request declares, and as UTF-8 when the request declares none or one that is not known. A body that holds nothing but whitespace SHALL count as no body.

#### Scenario: Declared charset
- **GIVEN** a `body` rule of type `string_required` with the argument `é`
- **WHEN** a request with the `Content-Type` `text/plain; charset=ISO-8859-1` is evaluated whose body is the single byte `E9`
- **THEN** the rule is satisfied

#### Scenario: Body of whitespace
- **GIVEN** a `body` rule of type `string_required` with an empty argument
- **WHEN** a request is evaluated whose body holds two spaces and a line feed
- **THEN** the rule fails, because there is no value to evaluate

### Requirement: Keyed rules
A rule with a `key` SHALL be evaluated against the values of the parameters or headers whose name equals the key without regard to letter case. A rule whose `key` is `*` SHALL be evaluated against the values of all parameters or all headers. Any other key SHALL be compared as it is written, also one that contains a `*`.

#### Scenario: Key comparison ignores case
- **GIVEN** a `headers` rule with the key `x-http-method-override` of type `string_required` with the argument `PUT`
- **WHEN** a request with the header `X-HTTP-Method-Override: PUT` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Wildcard key
- **GIVEN** a `parameters` rule with the key `*` of type `string_required` with the argument `888`
- **WHEN** a request with the query string `a=1&b=888` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Key that contains a star
- **GIVEN** a `parameters` rule with the key `tick*` of type `string_required` with the argument `goog`
- **WHEN** a request with the query string `ticker=GOOG` is evaluated
- **THEN** the rule fails

### Requirement: Rule type string_required
A `string_required` rule SHALL be satisfied when at least one evaluated value contains the `value_rule_arg`, ignoring letter case and whitespace around the argument. With an empty `value_rule_arg` it SHALL be satisfied when at least one value is present. It SHALL fail when there is no value to evaluate.

#### Scenario: Value contains the argument
- **GIVEN** a `parameters` rule with the key `ticker` of type `string_required` with the argument `g`
- **WHEN** a request with the query string `ticker=GOOG` is evaluated
- **THEN** the rule is satisfied

#### Scenario: One value of several is enough
- **GIVEN** a `parameters` rule with the key `ticker` of type `string_required` with the argument `goog`
- **WHEN** a request with the query string `ticker=MSFT&ticker=GOOG` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Empty argument requires presence only
- **GIVEN** a `headers` rule with the key `page_id` of type `string_required` with an empty argument
- **WHEN** a request with the header `page_id: home` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Absent key fails a required rule
- **GIVEN** a `headers` rule with the key `page_id` of type `string_required`
- **WHEN** a request without a `page_id` header is evaluated
- **THEN** the rule fails

### Requirement: Rule type regex_required
A `regex_required` rule SHALL be satisfied when the regular expression in `value_rule_arg` is found in at least one evaluated value. The expression SHALL be searched for in a value, and letter case SHALL count. The rule SHALL fail when there is no value to evaluate.

#### Scenario: Expression found
- **GIVEN** a `body` rule of type `regex_required` with the argument `"amount":\s*\d+`
- **WHEN** a request with the body `{"amount": 25}` is evaluated
- **THEN** the rule is satisfied

#### Scenario: Letter case counts
- **GIVEN** a `parameters` rule with the key `ticker` of type `regex_required` with the argument `goog`
- **WHEN** a request with the query string `ticker=GOOG` is evaluated
- **THEN** the rule fails

#### Scenario: Nothing to evaluate
- **GIVEN** a `body` rule of type `regex_required`
- **WHEN** a request without a body is evaluated
- **THEN** the rule fails

### Requirement: Rule type regex_optional
A `regex_optional` rule SHALL be satisfied when there is no value to evaluate. When there is a value, it SHALL be satisfied only when the regular expression in `value_rule_arg` is found in at least one evaluated value.

#### Scenario: Absent optional value
- **GIVEN** a `parameters` rule with the key `date` of type `regex_optional` with the argument `^\d{2}/\d{2}/\d{4}$`
- **WHEN** a request without a `date` parameter is evaluated
- **THEN** the rule is satisfied

#### Scenario: Present value must match
- **GIVEN** the same rule
- **WHEN** a request with the query string `date=tomorrow` is evaluated
- **THEN** the rule fails

### Requirement: Group and rule set satisfaction
A group SHALL be satisfied when every rule in it is satisfied. A rule set SHALL be satisfied when at least one of its groups that contains a rule is satisfied. A rule set without any rule SHALL NOT be satisfied.

#### Scenario: One satisfied group is enough
- **GIVEN** a rule set whose `headers` group fails and whose `url` group is satisfied
- **WHEN** the rule set is evaluated
- **THEN** the rule set is satisfied

#### Scenario: All rules of a group must hold
- **GIVEN** a rule set with only a `parameters` group of two rules, one satisfied and one failed
- **WHEN** the rule set is evaluated
- **THEN** the rule set is not satisfied

#### Scenario: Rule set without rules
- **GIVEN** the rule set `{"url": []}`
- **WHEN** the rule set is evaluated against any request
- **THEN** the rule set is not satisfied

### Requirement: Rule sets that are not well formed
A rule set that is not well formed SHALL never be satisfied. The system SHALL keep the text of such a rule set as the definitions state it, and it SHALL NOT refuse the definitions because of it.

#### Scenario: Imported scenario with a rule set that cannot be read
- **GIVEN** an imported scenario whose rule-set criterion is not valid JSON
- **WHEN** a request is routed to its dynamic-mode service
- **THEN** that scenario does not match, and its criterion still has the text of the document
