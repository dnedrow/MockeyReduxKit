# MockeyReduxKit

MockeyReduxKit is a Swift package for iOS that works with the definitions of [Mockey Redux](https://github.com/dnedrow/MockeyRedux), the mock server for HTTP services: its services, scenarios, plans, and twist configurations. The package is meant to become an embedded mock engine, which answers an app's own HTTP requests on the device.

So far, the package takes in a definitions document that a Mockey Redux server exported, keeps the definitions, and answers a request that an app hands to it. It does not yet intercept the requests of an app by itself, and it forwards no request to a real service.

The package is meant for debug and test builds of an app. "License" says why.

## Requirements

- iOS 15 or later
- Swift tools 6.4

## Importing a definitions document

A Mockey Redux server exports all of its definitions as one definitions document, which is JSON:

```shell
curl -s -o definitions.json http://localhost:8081/api/v1/definitions/export
```

A `DefinitionStore` holds the current definitions. An import puts the definitions of a document in the place of all definitions that the store held before:

```swift
import Foundation
import MockeyReduxKit

// The app chooses the file in which the definitions are kept.
let storage = FileDefinitionStorage(fileURL: storageFile)
let store = try DefinitionStore(storage: storage)

// Take in the document that a Mockey Redux server exported.
let document = try Data(contentsOf: exportedFile)
let imported = try await store.importDocument(document)

// Read the current definitions, at any time and from any task.
let current = await store.definitions
```

`storageFile` and `exportedFile` are file URLs that the app supplies. `imported` and `current` are values of the type `Definitions`. A value never changes: a later import gives the store a new one.

```swift
for service in current.services {
    print(service.name, service.mockURL, service.scenarios.map(\.name))
}
```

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

A store keeps its definitions in a storage:

- `FileDefinitionStorage` keeps them in one file, which is itself a definitions document. A save replaces the file in one step, and the definitions are there again when the app starts the next time.
- `InMemoryDefinitionStorage` keeps them in memory, and they are gone when the process ends. A store that is created without a storage uses it, which suits UI tests:

  ```swift
  let store = try DefinitionStore()
  ```

The package chooses no location for the file. The app decides where the file lies, and with that how it is protected and whether it is backed up. Keep in mind that scenarios can hold recorded responses of real services, with tokens and personal data in them.

An app can also supply a storage of its own, which is a type that conforms to `DefinitionStorage`.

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

An import into the store counts for the requests that the engine is handed afterwards. Any number of tasks can use one engine at the same time.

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

- It does not answer a request for a service in proxy mode, for a service without scenarios, or for a URL that no service matches. The result names the URL that the request is meant for, and the app decides what becomes of the request. The engine forwards nothing, and it registers no service for a URL that it does not know.
- It applies no plan. Every service answers as the document states it, also when the document designates a default plan, which a Mockey Redux server applies when it loads its definitions.
- It reads the regular expressions of rule sets with `NSRegularExpression`, whose dialect is that of ICU. Mockey Redux reads them as Java does. The two agree on the common expressions and differ in details: in ICU, `\d`, `\w`, and `\s` also match characters outside ASCII, and the flag `(?U)` of Java is not known.

## Development

Run the commands from the repository root:

```shell
swift build
swift test
swiftlint lint --strict Sources/MockeyReduxKit Tests/MockeyReduxKitTests Package.swift
```

The package is for iOS only. A Mac only builds it and runs its tests. The work is planned as OpenSpec changes in the directory `openspec`.

## License

The project is licensed under GPL-2.0-or-later, see [LICENSE](LICENSE).

GPL-2.0-or-later also covers an app that links the package and is distributed. The package is therefore meant for debug and test builds of an app.
