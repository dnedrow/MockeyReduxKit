# Proposal

## Why

MockeyReduxKit takes in a definitions document and keeps the definitions, but nothing answers a request yet. The next step toward the embedded mock engine is its answering core: given a request of an app, find the service that the request is meant for, and answer with the scenario that Mockey Redux (`mockey-kt`) would answer with.

The core comes first, and on its own. It takes a request as a value and gives a response as a value, so its behavior can be tested on a Mac without a network and without a simulator. The interception of an app's requests comes later, and it gets a finished core to stand on.

## What Changes

- Add a request and a response as values, and an engine that handles a request under the current definitions of a definition store.
- Route a request to a service. The target of a request is its own URL, without the query string. The enabled twist configuration rewrites the target first. A service is reached through its mock URL pattern or through one of its real URLs, and of several services the one with the most specific pattern wins.
- Answer in static mode with the default scenario of the service.
- Answer in dynamic mode with the scenario that matches the request best, by text criteria and by rule sets. When no scenario matches, the error scenario of the service answers, then the universal error scenario, and then the engine itself with the status 404.
- Read and evaluate rule sets, in the format of `mockey-kt`. A rule set that is not well formed is never satisfied.
- Build the response from the scenario: its status code, its headers in their order, and its body exactly as stored, encoded in the charset that the scenario declares. The response waits for the delay of its scenario or of its service.
- Leave a request alone that no scenario is to answer: a request for a service in proxy mode, for a service without scenarios, and for a URL that no service matches. The result says so and names the URL that the request is to be forwarded to. The engine itself opens no network connection.
- Describe the engine in `README.md`.

These stay out of this change, and `design.md` lists them as non-goals: the interception of `URLSession` requests, forwarding to real services, plans (the default plan of a document is still not applied), the tag filter, the inspection of requests with the request rules of a service and with inspectors, the request history, the registration of services for unknown targets, relative targets with the `/service/` convention of a Mockey Redux server, and changes to single definitions.

## Capabilities

### New Capabilities

- `request-routing`: How a request is mapped to a service: what its target is, how the enabled twist configuration rewrites the target, how targets and URL patterns are compared, which service wins when several match, and what happens when none does.
- `scenario-responses`: How a service answers with its scenarios in static and in dynamic mode: which scenario is chosen, how competing matches are scored, what answers when nothing matches, and how the status, the headers, the body, and the delay of the chosen scenario are applied.
- `rule-sets`: The format of a rule set and how a rule set is evaluated against a request: its groups, its rule types, when a rule, a group, and a rule set are satisfied, and what becomes of a rule set that is not well formed.
- `request-handling`: How the engine handles a request: under which definitions, what its result states, which requests it does not answer itself, and how it behaves when requests and imports happen at the same time.

### Modified Capabilities

None. The engine reads the current definitions of a definition store, and no requirement of `definition-storage` or `definitions-document` changes.

## Impact

- **Public API**: new types for the request, the response, the engine, and the result of a handled request. Nothing that exists is changed or removed.
- **`Package.swift`**: no new dependency, and iOS 15 stays the floor. Regular expressions come from Foundation.
- **Tests**: new suites for routing, scenario responses, rule sets, and the engine. Their cases follow the scenarios of the new specs, which are taken over from the specs and the tests of `mockey-kt` at commit `dd3fabc`, the commit that the fixture documents are pinned to.
- **Documentation**: `README.md` no longer says that nothing answers a request. It shows how to create an engine and how to handle a request.
- **`mockey-kt`**: is not changed. Its behavior for routing, scenario responses, and rule sets becomes behavior that this package follows.
- **Known difference**: a rule set of `mockey-kt` holds regular expressions of Java. This package reads them with Foundation, whose expressions are those of ICU. The two agree on the common syntax, and `design.md` names where they differ.
