# request-routing Specification

## Purpose

Defines how a request is mapped to a service: what the target of a request is, how the enabled twist configuration rewrites it, how targets and URL patterns are compared, which service is selected when several match, and what happens when none does.

## Requirements

### Requirement: The URL of a request is its target
The target of a request SHALL be the URL of the request as it is written, without its query string and without a fragment. The query string SHALL be what follows the first `?` of the URL, up to a fragment. A target that begins with `http://` or `https://`, in any letter case, is an absolute target.

#### Scenario: URL with a query string
- **WHEN** a request for `https://api.example.com/users?page=2` is handled
- **THEN** the target is `https://api.example.com/users`, and the query string is `page=2`

#### Scenario: URL without a query string
- **WHEN** a request for `https://api.example.com/users` is handled
- **THEN** the target is `https://api.example.com/users`, and the request has no query string

#### Scenario: URL with a fragment
- **WHEN** a request for `https://api.example.com/users?page=2#top` is handled
- **THEN** the target is `https://api.example.com/users`, and the query string is `page=2`

### Requirement: Only an absolute target is looked up
The system SHALL look up a service only for an absolute target. For any other target it SHALL select no service, whatever URL patterns the services have. Such a target comes from a request for a URL of another scheme or without a scheme, and from a twist pair that takes the scheme from a target.

#### Scenario: URL without a scheme
- **GIVEN** a service with the mock URL pattern `customer/{id}`
- **WHEN** a request for the URL `customer/7` is handled
- **THEN** no service is selected

#### Scenario: URL of another scheme
- **GIVEN** a service with the mock URL pattern `ftp://files.example.com/report`
- **WHEN** a request for `ftp://files.example.com/report` is handled
- **THEN** no service is selected

#### Scenario: Twisting takes the scheme away
- **GIVEN** an enabled twist configuration with the pair `https://api.example.com/customers/` to `customer/`, and a service with the mock URL pattern `customer/{id}`
- **WHEN** a request for `https://api.example.com/customers/7` is handled
- **THEN** no service is selected

### Requirement: Target normalization for matching
Before matching, the system SHALL percent-decode the target and ignore one slash at its end. It SHALL compare literal text without regard to letter case, and it SHALL treat an omitted port as the default port of the scheme. A URL pattern SHALL be compared in the same form.

#### Scenario: Default port is implied
- **WHEN** the target is `http://api.example.com:80/users` and a service has the pattern `http://api.example.com/users`
- **THEN** the target matches the pattern

#### Scenario: Default port of a pattern
- **WHEN** the target is `https://api.example.com/users` and a service has the pattern `https://api.example.com:443/users`
- **THEN** the target matches the pattern

#### Scenario: Letter case and trailing slash are ignored
- **WHEN** the target is `https://API.Example.com/Customers/123/` and a service has the pattern `https://api.example.com/customers/{id}`
- **THEN** the target matches the pattern

#### Scenario: Percent escapes are decoded
- **WHEN** the target is `https://api.example.com/hello%20world` and a service has the pattern `https://api.example.com/hello world`
- **THEN** the target matches the pattern

### Requirement: URL pattern matching
A variable in a URL pattern is a name in braces. A pattern SHALL match a target only when the whole target matches, where each variable matches one or more characters other than `/` and all other text matches literally. A match SHALL yield the value captured for each variable, percent-decoded and in the letter case in which the request wrote it.

#### Scenario: A variable matches one segment
- **WHEN** the target `https://api.example.com/customer/Ab12` is matched against the pattern `https://api.example.com/customer/{customerId}`
- **THEN** the pattern matches, and `customerId` has the value `Ab12`

#### Scenario: A variable does not span segments
- **WHEN** the target `https://api.example.com/id/23/otherid/23/test` is matched against the pattern `https://api.example.com/id/{ID}/test`
- **THEN** the pattern does not match

#### Scenario: The whole target must match
- **WHEN** the target `https://api.example.com/customer/123/orders` is matched against the pattern `https://api.example.com/customer/{id}`
- **THEN** the pattern does not match

#### Scenario: Several variables
- **WHEN** the target `http://example.com/hotels/1/bookings/42` is matched against the pattern `http://example.com/hotels/{hotel}/bookings/{booking}`
- **THEN** the pattern matches, with `hotel` equal to `1` and `booking` equal to `42`

#### Scenario: A variable beside literal text
- **WHEN** the target `https://api.example.com/report-2026.json` is matched against the pattern `https://api.example.com/report-{year}.json`
- **THEN** the pattern matches, and `year` has the value `2026`

### Requirement: Service lookup by mock URL and real URLs
The system SHALL consider a service a candidate for a target when the target matches the service's mock URL pattern or matches any of the service's real URLs treated as patterns. A service that the target reaches through several of its patterns SHALL be reached through the most specific of them.

#### Scenario: Match through a real URL
- **GIVEN** a service with the mock URL pattern `customer/{id}` and the real URL `http://api.example.com/customers/{id}`
- **WHEN** a request for `http://api.example.com/customers/7` is handled
- **THEN** that service is a candidate, and `id` has the value `7`

#### Scenario: Match through an absolute mock URL pattern
- **GIVEN** a service with the mock URL pattern `http://api.example.com/orders` and no real URL
- **WHEN** a request for `http://api.example.com/orders` is handled
- **THEN** that service is a candidate

#### Scenario: Match through any real URL
- **GIVEN** a service with the real URLs `http://qa1.example.com/customers/{id}` and `http://qa2.example.com/customers/{id}`
- **WHEN** a request for `http://qa2.example.com/customers/7` is handled
- **THEN** that service is a candidate

#### Scenario: A relative mock URL pattern is not reached by a URL
- **GIVEN** a service with the mock URL pattern `customer/{id}` and no real URL
- **WHEN** a request for `https://api.example.com/customer/7` is handled
- **THEN** that service is no candidate

#### Scenario: Several patterns of one service match
- **GIVEN** a service with the mock URL pattern `http://api.example.com/{kind}/{key}` and the real URL `http://api.example.com/customers/{id}`
- **WHEN** a request for `http://api.example.com/customers/7` is handled
- **THEN** that service is a candidate through its real URL, and `id` has the value `7`

### Requirement: The most specific service is selected
When more than one service is a candidate, the system SHALL select the one whose matching pattern has the fewest variables. Among those it SHALL select the pattern with the most literal characters, and among those the service that comes first in the definitions.

#### Scenario: A literal segment beats a variable
- **GIVEN** service A with the real URL `https://api.example.com/cid/{customerId}/feature/summary` and service B with the real URL `https://api.example.com/cid/{customerId}/feature/{featureId}`
- **WHEN** a request for `https://api.example.com/cid/42/feature/summary` is handled
- **THEN** service A is selected

#### Scenario: The variable pattern still serves other values
- **GIVEN** the same services A and B
- **WHEN** a request for `https://api.example.com/cid/42/feature/details` is handled
- **THEN** service B is selected

#### Scenario: Equal patterns
- **GIVEN** two services with the real URL `https://api.example.com/users`
- **WHEN** a request for `https://api.example.com/users` is handled
- **THEN** the service that comes first in the definitions is selected

### Requirement: The enabled twist configuration
A twist configuration SHALL be enabled when the settings name its identifier as the enabled twist configuration. When the settings name none, or an identifier that no twist configuration has, no twist configuration SHALL be enabled, and the target SHALL be used as it is written.

#### Scenario: No twist configuration enabled
- **GIVEN** definitions with a twist configuration, of which the settings enable none
- **WHEN** a request is handled
- **THEN** the target is used as it is written

#### Scenario: Enabled twist configuration that does not exist
- **GIVEN** settings that enable the twist configuration `twist-gone`, which the definitions do not hold
- **WHEN** a request is handled
- **THEN** the target is used as it is written

### Requirement: URL twisting before lookup
When a twist configuration is enabled, the system SHALL find, before service lookup, the first pair whose origination text occurs in the target and SHALL replace every occurrence of that text with the pair's destination text. Both texts SHALL be treated literally and in their letter case, and no later pair SHALL be applied. A pair without an origination text SHALL never apply, and the query string SHALL NOT be rewritten.

#### Scenario: Only the first matching pair applies
- **GIVEN** an enabled twist configuration with the pairs `qa1` to `qa2` and `example.com` to `example.org`, in that order
- **WHEN** a request for `http://qa1.example.com/orders` is handled
- **THEN** service lookup uses the target `http://qa2.example.com/orders`

#### Scenario: Every occurrence is replaced
- **GIVEN** an enabled twist configuration with the pair `qa1` to `qa2`
- **WHEN** a request for `http://qa1.example.com/qa1/orders` is handled
- **THEN** service lookup uses the target `http://qa2.example.com/qa2/orders`

#### Scenario: Origination text is literal
- **GIVEN** an enabled twist configuration with the pair `a.b` to `c`
- **WHEN** a request is handled whose target contains `axb` but not `a.b`
- **THEN** the target is unchanged

#### Scenario: The query string is not rewritten
- **GIVEN** an enabled twist configuration with the pair `qa1` to `qa2`
- **WHEN** a request for `http://api.example.com/orders?env=qa1` is handled
- **THEN** the target is `http://api.example.com/orders`, and the query string is `env=qa1`

### Requirement: A request that no service matches
When no service is selected for a request, the system SHALL NOT answer the request with a scenario or with a response of its own, and it SHALL NOT create a service for the target. The request-handling capability defines the result of such a request.

#### Scenario: Unknown URL
- **GIVEN** no service matches `https://api.example.com/v1/customers`
- **WHEN** a request for `https://api.example.com/v1/customers?active=true` is handled
- **THEN** the request gets no response, and the definitions hold the same services as before
