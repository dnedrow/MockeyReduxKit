# MockeyReduxKit

MockeyReduxKit is a Swift package for iOS that works with the definitions of [Mockey Redux](https://github.com/dnedrow/MockeyRedux), the mock server for HTTP services: its services, scenarios, plans, and twist configurations. The package is meant to become an embedded mock engine, which answers an app's own HTTP requests on the device.

So far, the package takes in a definitions document that a Mockey Redux server exported, keeps the definitions, applies their plans, and answers a request that an app hands to it. It does not yet intercept the requests of an app by itself, and it forwards no request to a real service.

The package is meant for debug and test builds of an app. "License" says why.

## Requirements

- iOS 15 or later
- Swift tools 6.4

The package has three library products, and each has the name of the module to import:

- `MockeyReduxKit` re-exports the other two, so `import MockeyReduxKit` gives an app the engine and the user interface. A target of an app or of another package depends on it with `.product(name: "MockeyReduxKit", package: "MockeyReduxKit")`.
- `MockeyReduxLib` is the engine, which the rest of this document describes. An app that shows no screens of the package can depend on it alone.
- `MockeyReduxUI` is meant for SwiftUI screens that an app can show. It depends on `MockeyReduxLib`, and it has no screens yet.

The examples below import `MockeyReduxLib`. They work the same way with `import MockeyReduxKit`.

## Importing a definitions document

A Mockey Redux server exports all of its definitions as one definitions document, which is JSON:

```shell
curl -s -o definitions.json http://localhost:8081/api/v1/definitions/export
```

A `DefinitionStore` holds the current definitions. An import puts the definitions of a document in the place of all definitions that the store held before:

```swift
import Foundation
import MockeyReduxLib

// The app chooses the file in which the definitions are kept.
let storage = FileDefinitionStorage(fileURL: storageFile)
let store = try DefinitionStore(storage: storage)

// Take in the document that a Mockey Redux server exported.
let document = try Data(contentsOf: exportedFile)
let imported = try await store.importDocument(document)

// Read the current definitions, at any time and from any task.
let current = await store.definitions
```

`storageFile` and `exportedFile` are file URLs that the app supplies. `imported` and `current` are values of the type `Definitions`. A value never changes: a later import or a plan gives the store a new one.

```swift
for service in current.services {
    print(service.name, service.mockURL, service.scenarios.map(\.name))
}
```

An import also applies the default plan of the document, when the document designates one. "Applying a plan" says what that means.

## A document that is refused

The reader is as strict as the reader of Mockey Redux. It refuses a document with a member that it does not know, a document without a member that must be there, and a document of a newer format version. It reads no part of a document that it refuses, and the store keeps the definitions that it had:

```swift
do {
    try await store.importDocument(document)
} catch let fault as DocumentFault {
    // The document was refused. The fault says what is wrong with it.
    print(fault)
} catch let failure as StorageFailure {
    // The definitions could not be saved. The failure says why.
    print(failure)
}
```

A fault names the member that it is about, for example:

```text
The document has the member 'services[0].scenarios[2].weight', which a definitions document does not have.
```

## Where the definitions are kept

A store keeps the definitions of the last import in a storage:

- `FileDefinitionStorage` keeps them in one file, which is itself a definitions document. A save replaces the file in one step, and the definitions are there again when the app starts the next time.
- `InMemoryDefinitionStorage` keeps them in memory, and they are gone when the process ends. A store that is created without a storage uses it, which suits UI tests:

  ```swift
  let store = try DefinitionStore()
  ```

The package chooses no location for the file. The app decides where the file lies, and with that how it is protected and whether it is backed up. Keep in mind that scenarios can hold recorded responses of real services, with tokens and personal data in them.

An app can also supply a storage of its own, which is a type that conforms to `DefinitionStorage`.

A storage holds the definitions as the document states them. What a plan changed is not saved, so a storage needs to know nothing of plans.

## Answering a request

A `MockeyEngine` answers requests with the current definitions of a store. The app hands it a request as a value and gets the result as a value. The engine opens no network connection and no listener:

```swift
let engine = MockeyEngine(store: store)

// A request needs a URL. It is a GET request without headers and without a body unless it says otherwise.
let request = MockRequest(url: url)
let result = try await engine.handle(request)

switch result.answer {
case .response(let response):
    // A scenario answered, or the engine itself with the status 404.
    print(response.statusCode, response.headers, response.body)
case .forward(let realURL):
    // The engine does not answer this request, which is meant for a real service.
    print(result.outcome, realURL)
}
```

`url` is the URL that the app requests, such as `https://api.example.com/customers/7`. A request can also state a method, headers, and a body:

```swift
let request = MockRequest(url: url, method: "POST", headers: headers, body: body)
```

The engine answers as a Mockey Redux server does:

- A service in static mode answers with its default scenario.
- A service in dynamic mode answers with the scenario that matches the request best, by its text criterion or by its rule set. Only a scenario whose method restriction admits the request can match. When no scenario matches, the error scenario of the service answers, then the universal error scenario, and then the engine itself with the status 404.
- The response waits for the delay of its scenario, or else for the delay of its service. The wait holds up no other request. `handle(_:)` throws a `CancellationError` when its task is canceled during the wait, and it throws nothing else.

An import into the store and a plan that the store applied count for the requests that the engine is handed afterwards. Any number of tasks can use one engine at the same time.

### The result of a request

`result.outcome` says what became of the request, and `result.answer` holds the response or the URL to forward the request to:

| Outcome | What happened | Answer |
|---|---|---|
| `scenarioServed` | A scenario answered as the mode of its service has it. | The response of the scenario |
| `errorScenarioServed` | No scenario matched, and an error scenario answered. | The response of the error scenario |
| `noScenarioMatched` | No scenario matched, and no error scenario is designated. | A response of the engine with the status 404 |
| `serviceForwards` | The service is in proxy mode, or it has no scenario. | The URL to forward to |
| `noServiceMatched` | No service matches the URL. | The URL to forward to |

The result also states the target of the request after twisting (`target`), the service that the request was routed to (`service`), the mode in which that service was handled (`responseMode`), and the scenario that gave the response (`scenario`). A result without a scenario says why in `explanation`. `response` and `forwardURL` give the two cases of the answer as optional values.

### How a request reaches a service

An app requests the real URLs of its services, so the URL of a request is its target. The query string is no part of the target. The twist configuration that is enabled rewrites the target, and then the service is looked up:

- A service is reached through one of its real URLs, or through its mock URL pattern when that pattern is an absolute URL.
- A relative mock URL pattern, such as `customer/{id}`, names no URL that an app requests. Its service is reached through its real URLs only.
- Only a target that begins with `http://` or `https://` is looked up.

### What the engine does not do

- It does not answer a request for a service in proxy mode, for a service without scenarios, or for a URL that no service matches. The result names the URL that the request is meant for, and the app decides what becomes of the request. The engine forwards nothing, and it registers no service for a URL that it does not know. A plan can put a service into proxy mode, and the engine then no longer answers the requests for that service.
- It does not create, change, or delete a plan, and it saves nothing of a plan that was applied. Plans are made on a Mockey Redux server.
- It reads the regular expressions of rule sets with `NSRegularExpression`, whose dialect is that of ICU. Mockey Redux reads them as Java does. The two agree on the common expressions and differ in details: in ICU, `\d`, `\w`, and `\s` also match characters outside ASCII, and the flag `(?U)` of Java is not known.

## Applying a plan

A plan is a named snapshot of the settings of several services. For each service that it names, it states the response mode, the delay, and the default scenario. Applying a plan puts all of those services into that state in one step. That switches an app from one situation to another, for example from the path on which everything succeeds to the one on which an order fails.

Plans are made on a Mockey Redux server, and they come with the definitions document. A store applies a plan of its current definitions by the name of the plan or by its identifier:

```swift
// By name, without regard to letter case and to the whitespace around the name.
let report = try await store.applyPlan(named: "Error path")

// By identifier.
try await store.applyPlan(planID)
```

`planID` is the identifier of a plan, as `current.plans` states it. Of several plans with one name, the first is applied. A plan counts for the requests that an engine is handed afterwards.

### The report of a plan

A plan refers to its services and to their scenarios by name, so it can name a service or a scenario that the definitions do not hold. Such a name does not keep the rest of the plan from being applied, and the report says what it was:

```swift
for item in report.skippedItems {
    // No service has the name that the item states, so the item was skipped.
    print(item.serviceName)
}
for unresolved in report.unresolvedScenarios {
    // The service has no scenario of that name. It got the response mode and the delay of its item,
    // and it kept its default scenario.
    print(unresolved.serviceName, unresolved.scenarioName)
}
```

`report.plan` is the plan that was applied. A caller that needs no report can ignore the result of the call.

### A plan that does not exist

Applying a plan fails for one reason only: the current definitions hold no plan with that name or that identifier. The error is a `PlanNotFound`, and the current definitions stay as they were:

```swift
do {
    try await store.applyPlan(named: "Silver path")
} catch {
    // The error states the name or the identifier that no plan has.
    print(error)
}
```

```text
No plan has the name 'Silver path'.
```

### The default plan

The settings of the definitions can designate one plan as the default plan. A store applies it whenever it loads definitions:

- When the store is created, it applies the default plan to the definitions of its storage. Every launch of an app therefore starts from the default plan.
- After an import, it applies the default plan to the definitions of the document. `importDocument(_:)` returns the definitions with that plan applied.

Definitions without a default plan stay as they were loaded. `DefinitionsDocument.definitions(from:)` reads a document and applies nothing.

After another plan was applied, the default plan can be applied again by its identifier:

```swift
if let defaultPlanID = await store.definitions.settings.defaultPlanID {
    try await store.applyPlan(defaultPlanID)
}
```

That puts the services that the default plan names back into its state. A service that only the other plan named stays as that plan put it.

### How long a plan lasts

A plan changes the current definitions only, and nothing of it is saved:

- The settings that a plan gave to services last until another plan changes them, until a document is imported, or until the app ends. A later plan leaves the services that it does not name as they are.
- The storage holds the definitions as they were imported. The next launch starts from them, with their default plan applied.

A plan can put a service into proxy mode. The engine does not answer a request for such a service, see "What the engine does not do".

## Development

Run the commands from the repository root:

```shell
swift build
swift test
swiftlint lint --strict Sources Tests Package.swift
```

The package is for iOS only. A Mac only builds it and runs its tests. The work is planned as OpenSpec changes in the directory `openspec`.

## License

The project is licensed under GPL-2.0-or-later, see [LICENSE](LICENSE).

GPL-2.0-or-later also covers an app that links the package and is distributed. The package is therefore meant for debug and test builds of an app.
