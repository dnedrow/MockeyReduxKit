# Design

## Context

See `proposal.md` for the motivation. The package holds the definitions model as immutable values, reads and writes definitions documents, and keeps the current definitions in a `DefinitionStore`, which is an actor. Nothing reads the definitions for a request yet. The constraints are unchanged: Swift tools 6.4 with `ApproachableConcurrency`, iOS 15 as the floor, strict SwiftLint, Swift Testing, and a Mac that builds the package and runs its tests.

The behavior comes from `mockey-kt` (Mockey Redux) at commit `dd3fabc`, the commit that the fixture documents are pinned to. Its engine handles a request in these steps: the enabled twist configuration rewrites the target, the request is routed to a service, inspectors and request rules inspect it, the service answers in its mode, the response waits for a delay, and the history records the exchange. These facts about it shape the design:

- Routing, matching, and rule evaluation are pure functions over one immutable value of the definitions. The engine compiles the URL patterns and the rule sets once for each value.
- A server reads the target of a request after `/service/` in the path, and a target is absolute (a URL) or relative. An app on a device sends its requests to the URLs of real services.
- Proxy mode, and a request for an absolute target that no service knows, need the network: the request is forwarded, and the answer is relayed.
- A rule set holds regular expressions of Java (`java.util.regex`).
- Kotlin compares and counts text by UTF-16 code unit. Swift compares a `String` by grapheme.

The earlier change left one point to this one: how an engine gets the latest definitions.

Two decisions come from the owner of the project. This change covers the answering core, without interception and without forwarding. The target of a request is its own URL.

## Goals / Non-Goals

**Goals:**

- The answer of `mockey-kt` for the same definitions and the same request, wherever a scenario answers.
- A core without input and output: a function from definitions and a request to a result, with the wait for a delay as its only effect.
- A result that tells a later interception layer what it needs: the response, or where the request goes, and why.
- No change to the public API that exists, no new dependency, and iOS 15 as the floor.

**Non-Goals:**

- Intercepting the requests of an app (`URLProtocol`), and making a request value from a `URLRequest`.
- Forwarding to real services: sending the request, relaying the answer, the cookies of real services, redirects, the outbound proxy, timeouts, the error scenario for a real service that fails, and the service delay of a relayed answer.
- Plans. No plan is applied, and neither is the default plan of a document, although `mockey-kt` applies it after a load.
- The tag filter.
- Inspection: the messages of the request rules of a service, inspectors, and response schemas.
- The request history and the last-used times.
- Registering a service for an unknown target, and every other change to single definitions.
- Relative targets: the `/service/` convention, the status 404 for an unknown relative target, and forwarding a relative target to the default real URL of its service.
- Diagnostics, such as a report of the rule sets that are not well formed.

## Decisions

The parts and how a request passes through them:

```
MockRequest (method, URL, headers, body)
      |
      v
+------------------+   current definitions   +------------------+
| engine (actor)   | <---------------------- | definition store |
+------------------+   one value per request +------------------+
      |  compiled once for each value: URL patterns, rule sets
      v
   target --> twist --> route ---------------------> no service:  forward
                          |
                          v
                 mode of the service --------------> proxy mode:  forward
                          |
          static:  default scenario
          dynamic: best match, else error scenario, else built-in 404
                          |
                          v
                 response, then the wait for its delay
      |
      v
HandledRequest (outcome, response or URL to forward to, target, service, mode, scenario, explanation)
```

### The engine is an actor of its own, on top of a definition store

`MockeyEngine` is created for a `DefinitionStore`, and `handle(_:)` takes a request and gives its result. The store keeps definitions, and the engine answers with them. An app imports documents through the store, as before.

*Alternatives:* A `handle` method of the store would mix keeping with answering, and the history and the tag filter of later changes would land in the store too. Free functions over a `Definitions` value would have no place for what is compiled from the definitions.

### One read of the definitions for each request, and one compilation for each value

The engine asks its store for the current definitions once, at the start of a request, and handles the whole request under that value. That is what makes a request during an import see the old definitions or the new ones, and never a mix.

The store counts the imports that took effect, in a revision that only this package sees. The engine keeps what it compiled, which is the URL patterns and the rule sets, for the revision that it last saw, and it compiles again when the store reports another one. This settles the open point of the earlier change. The engine waits for the store, which is one hop to another actor. Nothing has to be answered without waiting: a later interception layer handles each request in a task.

*Alternatives:* Compiling in the store at every import would teach the store about routing, and it would compile for a store that no engine uses. Comparing the definitions with `==` to notice a change would make the cost of a request depend on how fast two large values compare. Compiling for every request would compile every regular expression again and again.

### The core is a pure function, and the wait is its only effect

An internal function takes the compiled definitions and a request, and it returns the result together with the delay in milliseconds. It reads no clock and touches no state. The engine calls it, waits, and returns the result. Tests of routing, matching, and rule evaluation therefore need no time, and only the few tests of the delay itself measure it.

The function runs on the engine actor, which keeps the code simple and free of locks. A wait suspends and does not hold the actor.

### A request and a response are values of this package

`MockRequest` has a method, which is `GET` unless another one is given, a `URL`, headers, and a body as `Data`. `MockResponse` has a status code, headers, and a body as `Data`. Both use the `Header` type that scenarios already use, which keeps the order of headers and their repeated names.

The engine works on the text of the URL (`absoluteString`). What follows the first `?` is the query string, a fragment is dropped, and the rest is the target and the text that a `url` rule evaluates.

*Alternatives:* A `URLRequest` would bring the URL loading system into the core: a body can be a stream there, and reading it belongs to interception. A URL as a `String` would accept texts that are no URLs.

### The result says what happened, and it holds a response or a URL to forward to

`HandledRequest` states the outcome, the target after twisting, the service, the mode in which the service was handled, the scenario, and an explanation where no scenario answered. Its answer is an enumeration with two cases: a response, or the URL to forward the request to. A caller has to deal with both. The outcomes and their names follow the `Outcome` of `mockey-kt` where the same thing happens:

| Outcome | Answer | Service | Scenario |
|---|---|---|---|
| A scenario answered | Response | Yes | Yes |
| An error scenario answered | Response | Yes | Yes |
| No scenario matched | Built-in response, status 404 | Yes | No |
| The service forwards | URL to forward to | Yes | No |
| No service matches | URL to forward to | No | No |

The outcome and the answer are types nested in `HandledRequest`, so the package adds few names that an app may use itself. The URL to forward to is a `String`: twisting can make any text of a target, and whoever forwards makes a `URL` of it and deals with a text that is none.

*Alternatives:* An optional response would say neither why the engine did not answer nor where the request goes. An error for a request that is not answered would call a normal outcome a failure. A built-in status 502 for proxy mode would look like the answer of a mock, and a later layer could no longer tell it from one.

### A request that the engine does not answer is reported, not refused

A request for a service that is handled in proxy mode, and a request that no service matches, get a result without a response. The two have different outcomes, so a later layer can treat them differently: it can let the requests of a proxy-mode service through, and refuse a URL that no service knows. This change decides neither. No service is registered for an unknown URL, because that would be a change to the definitions.

The engine does not wait for the delay of a service before it gives such a result. In `mockey-kt` that delay holds back the relayed answer of the real service, so it belongs to the change that forwards.

### Only an absolute target is looked up

The owner decided that the target of a request is its own URL. A service is therefore reached through one of its real URLs or through an absolute mock URL pattern. A relative mock URL pattern such as `customer/{id}` is reached only when its service has a real URL that matches.

The engine looks up a service only for a target that begins with `http://` or `https://`. Every other target matches no service: the URL of another scheme, a URL without a scheme, and a target from which a twist pair took the scheme. The code of `mockey-kt` for relative targets is not ported: the status 404 for an unknown one, forwarding to the default real URL, and the status 502 for a service without a real URL.

*Alternatives:* Porting relative targets as well would add code for a path that no request of an app takes. The convention of a server, with a mock endpoint that the app names, can come as its own change. It would add behavior for URLs under that endpoint and change nothing for all other URLs.

### Routing, matching, and rule evaluation are ports of `mockey-kt`

Each part follows its Kotlin source, function by function, and its tests take over the cases of the Kotlin tests where they hold for URLs:

| Part | Source in `mockey-core` |
|---|---|
| Percent-decoding, default ports, outer slashes | `routing/UrlNormalization.kt` |
| URL patterns and what makes one more specific | `routing/UrlPattern.kt` |
| Candidates and the most specific service | `routing/RoutingTable.kt` |
| Twisting | `routing/Twisting.kt` |
| Parameters, form fields, and the body as text | `request/MockRequest.kt`, `request/ContentType.kt` |
| Default scenario, error scenarios, effective mode | `definitions/Designations.kt`, `model/Service.kt` |
| Eligibility, evaluation text, scores, best match | `response/ScenarioMatching.kt` |
| Static and dynamic answers, the built-in response | `response/ScenarioAnswer.kt` |
| Status, headers, and the encoded body | `response/ScenarioResponse.kt` |
| Which delay counts | `response/ResponseDelay.kt` |
| Rule set format and evaluation | `inspection/RuleSet.kt`, `inspection/RuleEvaluation.kt` |

The same structure lets the later changes follow the reference too. Not ported are the tag filter in routing, the registration of targets, inspection, and everything under `upstream`.

### Text is compared by code unit, as `mockey-kt` compares it

Where the reference looks for one text in another, or counts the characters of a text, the port works on UTF-16 code units and not on graphemes: for a text criterion in the evaluation text, for the argument of a `string_required` rule in a value, for an origination text in a target, and for the score of a text criterion. Where letter case does not count in such a comparison, both texts are put in lower case with `lowercased()` first, as the reference does with `lowercase()`. A precomposed `é` and an `e` with a combining accent therefore differ here as they do on a server.

*Alternative:* The comparison of Swift, by grapheme and canonical equivalence, is the better one for Unicode text in general. It would give other answers than a server for the same definitions.

### Regular expressions are those of Foundation

`NSRegularExpression` reads the expressions of a rule set, which are ICU regular expressions. It is available on iOS 15, and ICU is the dialect closest to Java. A rule set with an expression that ICU refuses is not well formed here, and it is never satisfied.

A probe of Foundation on the build host, held against the documentation of Java, shows where the two differ. `\d`, `\w`, and `\s` match beyond ASCII in ICU, and only ASCII in Java unless a flag says otherwise. ICU refuses the flag `(?U)`. ICU reads the expressions of the rule set documentation of `mockey-kt`, and it accepts named groups, possessive quantifiers, atomic groups, and the flags `(?i)`, `(?u)`, and `(?d)`, as Java does.

*Alternatives:* `Regex` of Swift needs iOS 16, and its syntax is further from Java. Translating expressions from Java to ICU has no end.

### Rule sets are read with the JSON reader of Foundation

`JSONSerialization` reads the text of a rule set, and the checks of `mockey-kt` run on the tree that it gives. Three differences from the reader of `mockey-kt` are known:

- The text of a number is not kept: `1.50` becomes `1.5`. The spec therefore promises the text of a whole number only.
- The order of the members is not kept. Nothing in this change depends on it: neither whether a rule set is satisfied nor its score does. Inspection messages will need it.
- On the build host, a comma after the last entry is accepted. `mockey-kt` refuses it.

*Alternative:* A strict JSON reader of this package, of about 150 lines, would remove all three. It is worth its code when inspection messages come, which need the order anyway.

### A body is encoded character by character where the charset has gaps

The name of a charset is looked up with Core Foundation, which knows the IANA names. The body is encoded strictly and as a whole. When the charset cannot encode all of it, the body is encoded one Unicode scalar at a time, and each scalar that the charset cannot encode becomes `?`. A body in `UTF-16` is written as `mockey-kt` writes it, with a byte order mark and the high byte first.

*Alternative:* The lossy conversion of Foundation was probed and is not used. It does not always give `?`: an `é` in ASCII became the byte `FF`, and one character outside the Basic Multilingual Plane became two `?`.

### The wait is a sleep of the task, and a canceled wait throws

The engine waits with `Task.sleep(nanoseconds:)`, which iOS 15 has. `handle(_:)` throws a `CancellationError` when its task is canceled during the wait, and nothing else. Callers write `try await`, and a canceled request never looks like one that was answered.

*Alternatives:* A `handle` that does not throw and returns early would hand out a response that did not wait. A clock that tests put in would add a seam for something that short real delays test as well: "no sooner than" holds on any machine.

### Explanations are sentences of `mockey-kt` where it has them

The built-in response and the request that no service matches use the sentences of the reference: `No scenario of the service 'Orders' matches the request, and no error scenario is defined: the service has none, and there is no universal error scenario.` and `No service matches the target 'https://api.example.com/v1/customers'.` The two explanations of a service that forwards are new: one for a service in proxy mode, and one for a service that has no scenario.

### Folders and names

The code goes into the folders `Request`, `Response`, `Routing`, `RuleSets`, and `Engine`, beside `Model`, `Document`, and `Storage`. Four types are public, with the names that `mockey-kt` has for them: `MockeyEngine`, `MockRequest`, `MockResponse`, and `HandledRequest`. Everything else is internal, and the tests of the internal parts use `@testable import`.

## Risks / Trade-offs

- [Services answer as the document states them, not as its default plan would set them] → The earlier change named this risk, and now it is real: a Mockey Redux server applies the default plan after it loads definitions. `README.md` says that plans are not applied. The change that adds plans applies the default plan at startup and after an import.
- [An expression means something else in ICU than in Java] → The differences lie outside ASCII and in rare flags. Tests pin the expressions of the rule set documentation of `mockey-kt`. `README.md` names the dialect.
- [The JSON reader of Foundation is more lenient than the one of `mockey-kt`, and it can change with the operating system] → A rule set that `mockey-kt` saved is strict JSON, so the difference shows only for rule sets that came from elsewhere. The strict reader is the way out.
- [Letter case outside ASCII] → `lowercased()` of Swift and `lowercase()` of Kotlin were not compared. The tests pin ASCII.
- [Charsets other than UTF-8, ISO-8859-1, windows-1252, and UTF-16] → Their bytes were not compared with `mockey-kt`. A charset gets a test when it turns up in practice.
- [A twist pair can take the scheme from a target] → No service is looked up for such a target, and the URL to forward to is no URL then. `mockey-kt` would handle it as a relative target. The change that adds forwarding decides what becomes of such a request.
- [Requests are matched one at a time on the engine actor] → Matching one request is short, and waits do not hold the actor. An expression that backtracks without end would hold up every request, where `mockey-kt` holds up only its own. Matching can move off the actor later without a change to the API.
- [`mockey-kt` changes its behavior] → The commit that was ported is recorded with the fixtures. A later commit is taken over on purpose, with its tests.
- [Public API is hard to take back] → Four types are added, and the parts that may still move stay internal.

## Open Questions

- Should the result state the values of the URL variables? No caller needs them yet.
- Does the interception layer let a request through that the engine does not answer, or does it refuse the request unless the app says otherwise?
- Should `mockey-kt` publish its tables of routing and matching cases, so that both repositories test the same cases?
