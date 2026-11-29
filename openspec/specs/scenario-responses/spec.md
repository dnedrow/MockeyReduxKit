# scenario-responses Specification

## Purpose

Defines how a service answers a request with its scenarios in static and in dynamic mode: which scenario is chosen, how competing matches are scored, what answers when nothing matches, and how the status, the headers, the body, and the delay of the chosen scenario are applied.

## Requirements

### Requirement: The mode in which a service is handled
A service with at least one scenario SHALL be handled in its response mode. A service without scenarios SHALL be handled in proxy mode, whatever its response mode is. A service that is handled in proxy mode SHALL NOT answer with a scenario: the request-handling capability defines what becomes of its requests.

#### Scenario: Service without scenarios
- **GIVEN** a service in static mode that has no scenario
- **WHEN** a request is routed to the service
- **THEN** the service is handled in proxy mode

#### Scenario: Proxy mode with scenarios
- **GIVEN** a service in proxy mode that has a scenario whose text criterion the request contains
- **WHEN** a request is routed to the service
- **THEN** no scenario of the service answers

### Requirement: Static mode returns the default scenario
In static mode the system SHALL respond with the status code, headers, and body of the service's default scenario, whatever the content of the request and whatever match criteria or method restrictions the scenarios carry.

#### Scenario: Default scenario served for any request
- **GIVEN** a static-mode service whose default scenario returns status 200 and the body `{"plan":"gold"}`
- **WHEN** any request is routed to the service
- **THEN** the response has status 200 and the body `{"plan":"gold"}`

#### Scenario: Criteria and restrictions have no say
- **GIVEN** a static-mode service whose default scenario is restricted to `POST` and has a text criterion that the request does not contain
- **WHEN** a `GET` request is routed to the service
- **THEN** the default scenario answers

### Requirement: The default scenario of a service
The default scenario of a service SHALL be the scenario that the service designates. When the service designates none, or one that is none of its scenarios, the default scenario SHALL be the first scenario of the service.

#### Scenario: Designated scenario
- **GIVEN** a static-mode service with the scenarios `silver` and `gold`, in that order, that designates `gold` as its default scenario
- **WHEN** a request is routed to the service
- **THEN** the scenario `gold` answers

#### Scenario: No designation
- **GIVEN** a static-mode service with the scenarios `silver` and `gold`, in that order, that designates no default scenario
- **WHEN** a request is routed to the service
- **THEN** the scenario `silver` answers

#### Scenario: Designation that names none of the scenarios
- **GIVEN** a static-mode service with the scenarios `silver` and `gold`, in that order, whose default scenario is `scn-gone`
- **WHEN** a request is routed to the service
- **THEN** the scenario `silver` answers

### Requirement: Method restriction in dynamic mode
In dynamic mode a scenario SHALL be eligible for a request only if its method restriction is empty, is `*`, or equals the request method without regard to letter case.

#### Scenario: Restricted scenario is skipped
- **GIVEN** a dynamic-mode service with a scenario restricted to `POST`
- **WHEN** a `GET` request is routed to the service that would otherwise match that scenario
- **THEN** that scenario is not selected

#### Scenario: Wildcard restriction accepts every method
- **GIVEN** a dynamic-mode service with a scenario whose method restriction is `*`
- **WHEN** a `DELETE` request is routed to the service that matches that scenario
- **THEN** that scenario is eligible

#### Scenario: Letter case of the method does not count
- **GIVEN** a dynamic-mode service with a scenario restricted to `post`
- **WHEN** a `POST` request is routed to the service that matches that scenario
- **THEN** that scenario is eligible

### Requirement: Evaluation text for text criteria
For text criteria the system SHALL build an evaluation text from the values captured by the matched URL pattern, the query string of the request without its empty parameters, and the request body, in that order and with nothing between them. It SHALL decode that text as form data: a `+` stands for a space, and a percent escape for a byte of UTF-8 text. Literal parts of the URL and the headers SHALL NOT be part of the evaluation text.

#### Scenario: Captured variable value is evaluated
- **GIVEN** a dynamic-mode service with the real URL `https://api.example.com/customer/{id}` and a scenario with the text criterion `123`
- **WHEN** a `GET` request for `https://api.example.com/customer/123` is handled
- **THEN** the scenario matches

#### Scenario: Query string is evaluated after decoding
- **GIVEN** a scenario with the text criterion `name=jane doe`
- **WHEN** a request with the query string `name=jane%20doe` is routed to its service
- **THEN** the scenario matches

#### Scenario: A plus sign stands for a space
- **GIVEN** a scenario with the text criterion `jane doe`
- **WHEN** a request with the query string `name=jane+doe` is routed to its service
- **THEN** the scenario matches

#### Scenario: Request body is evaluated
- **GIVEN** a scenario with the text criterion `<tier>gold</tier>`
- **WHEN** a request whose body contains `<tier>gold</tier>` is routed to its service
- **THEN** the scenario matches

#### Scenario: The parts follow each other directly
- **GIVEN** a dynamic-mode service with the real URL `https://api.example.com/customer/{id}` and a scenario with the text criterion `7page`
- **WHEN** a `GET` request for `https://api.example.com/customer/7?page=2` is handled
- **THEN** the scenario matches

#### Scenario: An empty parameter is left out
- **GIVEN** a scenario with the text criterion `a=1&b=2`
- **WHEN** a request with the query string `a=1&&b=2` is routed to its service
- **THEN** the scenario matches

#### Scenario: Literal URL text is not evaluated
- **GIVEN** a dynamic-mode service with the real URL `https://api.example.com/orders/list` and a scenario with the text criterion `orders`
- **WHEN** a `GET` request for `https://api.example.com/orders/list` without a query string and without a body is handled
- **THEN** the scenario does not match

#### Scenario: Headers are not evaluated
- **GIVEN** a scenario with the text criterion `gold`
- **WHEN** a request with the header `X-Tier: gold`, without a query string and without a body, is routed to its service
- **THEN** the scenario does not match

### Requirement: Text criterion matching and score
A scenario with a text criterion SHALL match when the evaluation text contains the criterion as it is written, without regard to letter case. Its score SHALL be the length of the criterion without the whitespace around it, counted in UTF-16 code units as Mockey Redux counts it.

#### Scenario: Case-insensitive containment
- **GIVEN** a scenario with the text criterion `GOOG`
- **WHEN** a request with the query string `ticker=goog` is routed to its service
- **THEN** the scenario matches with a score of 4

#### Scenario: Whitespace around the criterion
- **GIVEN** a scenario whose text criterion is `gold` with one space before it and one space after it
- **WHEN** a request with the query string `q=a+gold+b` and a request with the query string `q=gold` are routed to its service
- **THEN** the scenario matches the first request with a score of 4, and it does not match the second request

### Requirement: Rule criterion matching and score
A scenario with a rule-set criterion SHALL match when the request satisfies the rule set as defined by the rule-sets capability. Its score SHALL be the number of rules that the request satisfies, in all groups of the rule set.

#### Scenario: Rule set satisfied
- **GIVEN** a scenario whose rule set has one `url` rule of type `regex_required` with the argument `\b123\b`
- **WHEN** a `GET` request for `https://api.example.com/customer/123` is routed to its service
- **THEN** the scenario matches with a score of 1

#### Scenario: Rules of a group that is not satisfied count too
- **GIVEN** a scenario whose rule set has a `headers` group with one rule that the request satisfies and one that it fails, and a `url` group with one rule that the request satisfies
- **WHEN** the request is routed to its service
- **THEN** the scenario matches with a score of 2

#### Scenario: Rule set that is not well formed
- **GIVEN** a scenario whose rule-set criterion is the text `not a rule set`
- **WHEN** a request is routed to its dynamic-mode service
- **THEN** the scenario does not match

### Requirement: Best match selection
Among eligible scenarios that match, the system SHALL select the one with the highest score. When scores are equal it SHALL select the scenario whose name sorts first without regard to letter case, and when names are also equal the one that comes first in the service. A scenario without a match criterion SHALL never be selected in dynamic mode.

#### Scenario: Longer text criterion wins
- **GIVEN** scenario A with the text criterion `123` and scenario B with the text criterion `ABC123`
- **WHEN** a request whose evaluation text contains `ABC123` is routed to their service
- **THEN** scenario B is selected

#### Scenario: Equal scores are resolved by name
- **GIVEN** scenarios named `beta` and `Alpha`, in that order, each with a different three-character text criterion
- **WHEN** a request whose evaluation text contains both criteria is routed to their service
- **THEN** the scenario named `Alpha` is selected

#### Scenario: Equal scores and equal names
- **GIVEN** two scenarios named `gold`, each with a different three-character text criterion
- **WHEN** a request whose evaluation text contains both criteria is routed to their service
- **THEN** the scenario that comes first in the service is selected

#### Scenario: A text criterion and a rule set compete by their scores
- **GIVEN** a scenario with the text criterion `gold`, and a scenario with a rule set of which the request satisfies five rules
- **WHEN** a request that matches both is routed to their service
- **THEN** the scenario with the rule set is selected

#### Scenario: Scenario without a criterion is ignored
- **GIVEN** a dynamic-mode service whose only scenario has no match criterion
- **WHEN** a request is routed to the service
- **THEN** that scenario is not selected, and the no-match handling applies

### Requirement: Error scenario fallback when nothing matches
When no scenario matches in dynamic mode, the system SHALL respond with the service's error scenario if one is designated, and otherwise with the universal error scenario if one is designated. It SHALL use that scenario's status code, headers, and body.

#### Scenario: Service error scenario is used first
- **GIVEN** a dynamic-mode service with an error scenario that returns status 500 and the body `service error`, and a universal error scenario that returns the body `universal error`
- **WHEN** a request that matches no scenario is routed to the service
- **THEN** the response has status 500 and the body `service error`

#### Scenario: Universal error scenario is used second
- **GIVEN** a dynamic-mode service without an error scenario, and a universal error scenario of another service that returns status 503 and the header `Retry-After: 30`
- **WHEN** a request that matches no scenario is routed to the service
- **THEN** the response has status 503, the header `Retry-After: 30`, and the universal error scenario's body

### Requirement: Error scenario designations that name nothing
The error scenario of a service SHALL count only when the service designates one of its own scenarios. The universal error scenario SHALL count only when the settings designate a scenario of a service that the definitions hold. Any other designation SHALL be passed over.

#### Scenario: Service designates a scenario that it does not have
- **GIVEN** a dynamic-mode service whose error scenario is `scn-gone`, which none of its scenarios has, and a universal error scenario that returns status 503
- **WHEN** a request that matches no scenario is routed to the service
- **THEN** the response is that of the universal error scenario

#### Scenario: Universal error scenario that does not exist
- **GIVEN** a dynamic-mode service without an error scenario, and settings whose universal error scenario names a service that the definitions do not hold
- **WHEN** a request that matches no scenario is routed to the service
- **THEN** the built-in response applies

### Requirement: Built-in response when no fallback exists
When no scenario matches in dynamic mode and no error scenario counts, the system SHALL respond with status 404 and a plain-text body in UTF-8. The body SHALL name the service and explain that no scenario matched and that no error scenario is defined. The response SHALL carry the header `Content-Type: text/plain; charset=utf-8` and no other header.

#### Scenario: No match and no error scenario
- **GIVEN** a dynamic-mode service named `Orders` with no error scenario, and no universal error scenario
- **WHEN** a request that matches no scenario is routed to the service
- **THEN** the response has status 404, its only header is `Content-Type: text/plain; charset=utf-8`, and its body names the service `Orders`

### Requirement: Status and headers of the selected scenario
The response SHALL carry the selected scenario's status code and every one of its headers in their stored order, including headers that share a name. It SHALL carry no other header.

#### Scenario: Status and headers are applied
- **GIVEN** a selected scenario with status 201 and the headers `Location: /orders/9` and `X-Trace: a`
- **WHEN** the response is given
- **THEN** the response has status 201 and carries both headers with those values, in that order

#### Scenario: Repeated header names are kept
- **GIVEN** a selected scenario with the headers `Set-Cookie: a=1`, `Content-Type: application/json`, and `Set-Cookie: b=2`, in that order
- **WHEN** the response is given
- **THEN** the response carries those three headers in that order

#### Scenario: No header is added
- **GIVEN** a selected scenario without headers
- **WHEN** the response is given
- **THEN** the response carries no header

### Requirement: Body fidelity
The system SHALL give the selected scenario's response body exactly as stored. It SHALL NOT add, remove, or alter any character.

#### Scenario: No trailing line break is added
- **GIVEN** a selected scenario whose body is the 11 characters `{"ok":true}`
- **WHEN** the response is given
- **THEN** the response body is exactly those 11 characters and nothing follows them

#### Scenario: Empty body
- **GIVEN** a selected scenario with an empty body
- **WHEN** the response is given
- **THEN** the response body has no bytes

### Requirement: Body encoding
The system SHALL encode a scenario's body as UTF-8 unless the scenario's first `Content-Type` header declares another charset, in which case it SHALL encode the body in that charset. It SHALL find the header and its `charset` parameter in any letter case. A charset that is not known SHALL count as none declared, and a character that the charset cannot encode SHALL be sent as `?`.

#### Scenario: UTF-8 by default
- **GIVEN** a selected scenario with no `Content-Type` header and the body `é`
- **WHEN** the response is given
- **THEN** the body is the two bytes `C3 A9`

#### Scenario: Declared charset is honored
- **GIVEN** a selected scenario with the header `Content-Type: text/plain; charset=ISO-8859-1` and the body `é`
- **WHEN** the response is given
- **THEN** the body is the single byte `E9`

#### Scenario: Letter case and quotes
- **GIVEN** a selected scenario with the header `content-type: Text/Plain; Format=flowed; CHARSET="iso-8859-1"` and the body `é`
- **WHEN** the response is given
- **THEN** the body is the single byte `E9`

#### Scenario: Charset that is not known
- **GIVEN** a selected scenario with the header `Content-Type: text/plain; charset=no-such-charset` and the body `é`
- **WHEN** the response is given
- **THEN** the body is the two bytes `C3 A9`

#### Scenario: Character that the charset cannot encode
- **GIVEN** a selected scenario with the header `Content-Type: text/plain; charset=ISO-8859-1` and the body `€`
- **WHEN** the response is given
- **THEN** the body is the single byte `3F`, which is `?`

#### Scenario: Several Content-Type headers
- **GIVEN** a selected scenario with the headers `Content-Type: text/plain; charset=ISO-8859-1` and `Content-Type: text/plain; charset=UTF-8`, in that order, and the body `é`
- **WHEN** the response is given
- **THEN** the body is the single byte `E9`

### Requirement: Response delay
Before giving a response that a scenario produced, the system SHALL wait for that scenario's delay when it is greater than 0, and otherwise for the service's delay. Before giving its built-in response for a request that no scenario matched, it SHALL wait for the service's delay. A delay that is not greater than 0 SHALL be none. Waiting for one request SHALL NOT postpone the handling of any other request.

#### Scenario: Scenario delay overrides a shorter service delay
- **GIVEN** a service with a delay of 100 ms and a selected scenario with a delay of 500 ms
- **WHEN** a request is handled
- **THEN** the response is given no sooner than 500 ms after the request was handed over

#### Scenario: Scenario delay overrides a longer service delay
- **GIVEN** a service with a delay of 5,000 ms and a selected scenario with a delay of 100 ms
- **WHEN** a request is handled
- **THEN** the response is given no sooner than 100 ms after the request was handed over, and without waiting for 5,000 ms

#### Scenario: Service delay applies when the scenario has none
- **GIVEN** a service with a delay of 100 ms and a selected scenario with a delay of 0
- **WHEN** a request is handled
- **THEN** the response is given no sooner than 100 ms after the request was handed over

#### Scenario: Error scenario waits as any scenario does
- **GIVEN** a dynamic-mode service with a delay of 100 ms and an error scenario with a delay of 300 ms
- **WHEN** a request that matches no scenario is handled
- **THEN** the response is given no sooner than 300 ms after the request was handed over

#### Scenario: Built-in response waits for the service delay
- **GIVEN** a dynamic-mode service with a delay of 100 ms, no error scenario, and no universal error scenario
- **WHEN** a request that matches no scenario is handled
- **THEN** the response with status 404 is given no sooner than 100 ms after the request was handed over

#### Scenario: Other requests are not held up
- **GIVEN** one request is waiting for a delay of 5,000 ms
- **WHEN** a second request for a service with no delay is handled
- **THEN** the second response is given without waiting for the first
