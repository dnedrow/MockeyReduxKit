# MockeyReduxKit

MockeyReduxKit is a Swift package for iOS that works with the definitions of [Mockey Redux](https://github.com/dnedrow/MockeyRedux), the mock server for HTTP services: its services, scenarios, plans, and twist configurations. The package is meant to become an embedded mock engine, which answers an app's own HTTP requests on the device.

So far, the package takes in a definitions document that a Mockey Redux server exported, keeps the definitions, applies their plans, remembers the settings that are picked for a service, and answers a request that an app hands to it. It also has SwiftUI screens on which a person picks those settings and applies the plans. It does not yet intercept the requests of an app by itself, and it forwards no request to a real service.

The package is meant for debug and test builds of an app. "License" says why.

## Requirements

- iOS 18 or later
- Swift tools 6.4

The package has three library products, and each has the name of the module to import:

- `MockeyReduxKit` re-exports the other two, so `import MockeyReduxKit` gives an app the engine and the user interface. A target of an app or of another package depends on it with `.product(name: "MockeyReduxKit", package: "MockeyReduxKit")`.
- `MockeyReduxLib` is the engine, which the rest of this document describes. An app that shows no screens of the package can depend on it alone.
- `MockeyReduxUI` has the SwiftUI screens that an app can show, which "Showing the screens" describes. It depends on `MockeyReduxLib`.

The examples below import `MockeyReduxLib`, and the one of "Showing the screens" imports `MockeyReduxUI` as well. They work the same way with `import MockeyReduxKit`.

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

`storageFile` and `exportedFile` are file URLs that the app supplies. `imported` and `current` are values of the type `Definitions`. A value never changes: a later import, a plan, or a pick gives the store a new one.

```swift
for service in current.services {
    print(service.name, service.mockURL, service.scenarios.map(\.name))
}
```

The definitions also answer what the engine works out from them. `service(_:)` finds a service by its identifier, and `defaultPlan` is the default plan, when the settings designate a plan that the definitions hold. A service states its `defaultScenario`, which is its first scenario when it designates none, its `errorScenario`, and its `effectiveResponseMode`. That is the mode in which the service is handled: proxy for a service without scenarios, whatever its response mode is.

An import also applies the default plan of the document, when the document designates one. "Applying a plan" says what that means. It drops the picks that were made before as well, see "Picking a setting".

## A document that is refused

The reader is as strict as the reader of Mockey Redux. It refuses a document with a member that it does not know, a document without a member that must be there, and a document of a newer format version. It reads no part of a document that it refuses, and the store keeps the definitions that it had:

```swift
do {
    try await store.importDocument(document)
} catch let fault as DocumentFault {
    // The document was refused. The fault says what is wrong with it.
    print(fault)
} catch let failure as StorageFailure {
    // The storage could not save the definitions, or it could not drop the picks. The failure says why.
    print(failure)
}
```

A fault names the member that it is about, for example:

```text
The document has the member 'services[0].scenarios[2].weight', which a definitions document does not have.
```

## Where the definitions are kept

A store keeps two things in its storage: the definitions of the last import, and the record of the picks that were made since. "Picking a setting" says what a pick is.

- File storage (`FileDefinitionStorage`) keeps the definitions in one file, which is itself a definitions document, and the record in a second file beside it. A save replaces its file in one step, and both are there again when the app starts the next time.
- In-memory storage (`InMemoryDefinitionStorage`) keeps both in memory, and they are gone when the process ends. A store that is given no storage uses it, which suits UI tests:

  ```swift
  let store = try DefinitionStore()
  ```

The package chooses no location for the files. The app decides where the file of the definitions lies, and with that how it is protected and whether it is backed up. Keep in mind that scenarios can hold recorded responses of real services, with tokens and personal data in them.

The record lies in the same directory, under the name of the file of the definitions with `.picks` in front of its extension: `definitions.json` gives `definitions.picks.json`. The file exists only while there are picks, and `pickRecordURL` of the storage states its place. The record holds identifiers of services and of scenarios, and no response. A directory of their own for both files is the simplest way to protect them alike and to keep both out of a backup.

An app can also supply custom storage, which is a type that conforms to `DefinitionStorage`. Custom storage keeps the definitions that it is given, and it keeps the record of picks as bytes that it gives back as they are. This one keeps both in properties, where an app would keep them with its own data:

```swift
struct AppStorage: DefinitionStorage {
    private var definitions = Definitions.empty
    private var pickRecord: Data?

    func load() -> Definitions {
        definitions
    }

    mutating func save(_ definitions: Definitions) {
        self.definitions = definitions
    }

    // The record of picks is bytes that the storage does not read. `nil` means to keep no record.
    func loadPickRecord() -> Data? {
        pickRecord
    }

    mutating func savePickRecord(_ record: Data?) {
        pickRecord = record
    }
}
```

Storage holds the definitions as the document states them. What a plan changed is not saved, so storage needs to know nothing of plans, and what was picked is in the record alone.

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

An import into the store, a plan that the store applied, and a pick count for the requests that the engine is handed afterwards. Any number of tasks can use one engine at the same time.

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
- It does not create, change, or delete a plan, and it saves nothing of a plan that was applied. Plans are made on a Mockey Redux server. What a store remembers of a plan is the picks of a plan that was picked, see "Picking a setting".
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

- When the store is created, it applies the default plan to the definitions of its storage. Every launch of an app therefore starts from the default plan, and the picks of the storage are applied after it.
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

- The settings that a plan gave to services last until another plan or a pick changes them, until a document is imported, or until the app ends. A later plan leaves the services that it does not name as they are.
- The storage holds the definitions as they were imported. The next launch starts from them, with their default plan applied, and with the picks after it.

A plan can put a service into proxy mode. The engine does not answer a request for such a service, see "What the engine does not do".

To have the settings of a plan last until the next launch, pick the plan, as the next section describes.

## Picking a setting

A pick is a choice for one service that the store remembers. It is meant for a screen on which a person chooses how a service answers. The choice is still there when the app starts the next time, so it also counts for the requests that an app sends while it launches.

A pick names a service by its identifier, and it gives that service one of the settings that a plan gives it, which are the default scenario, the response mode, and the delay:

```swift
// The default scenario, which answers in static mode.
try await store.pickDefaultScenario(scenarioID, for: serviceID)

// The response mode.
try await store.pickResponseMode(.static, for: serviceID)

// The delay of a response in milliseconds.
let service = try await store.pickDelay(milliseconds: 500, for: serviceID)
```

`serviceID` and `scenarioID` are identifiers as `current.services` states them. Each call returns the service as it is after the pick, and every other setting of that service stays as it is. A pick counts for the requests that an engine is handed afterwards.

A plan can be picked as well, by its name or by its identifier. That changes the services as applying the plan does, and it gives the same report. What differs is that the settings of the plan are remembered:

```swift
let report = try await store.pickPlan(named: "Error path")
try await store.pickPlan(planID)
```

### What is remembered

With file storage, the picks are there again when the app starts the next time. A store applies them when it is created, after the default plan. A picked setting then counts in the place of the one that the document and its default plan give, and every setting that was not picked is as they give it. A store with in-memory storage keeps its picks as long as the process lasts.

A pick lasts until another pick changes the same setting of the same service, until the picks are taken back, or until a document is imported. An import drops all picks, because they were made for the definitions from before. That holds also when the same document is imported again.

The picks are kept in a record beside the definitions, see "Where the definitions are kept". A record that cannot be read, or that was made for other definitions, never keeps a store from starting: the store starts without picks. A record that cannot be read keeps no document from being imported either.

Picks that an import dropped stay dropped. The storage can be left with the record of an earlier document, for example when the app is ended in the middle of an import. That record counts for nothing, and an import of the earlier document removes it before it saves the definitions. An import that cannot remove it fails with a `StorageFailure` and changes nothing, because the picks of that record would count again otherwise.

### Reading the picks

A store states what is picked, which a screen needs to mark a picked setting:

```swift
let picks = await store.picks

if let picked = picks.settings[serviceID], let delay = picked.delayMillis {
    // A delay was picked for the service.
    print(delay)
}
```

`picks.settings` has an entry for each service that has a pick, under the identifier of that service. Of an entry, `defaultScenarioID`, `responseMode`, and `delayMillis` are each `nil` unless that setting was picked. `picks.isEmpty` says whether nothing is picked.

`service(_:)` of the definitions finds the service that an identifier names:

```swift
let current = await store.definitions
let pickedServices = picks.settings.keys.compactMap { current.service($0) }
```

The picks can be read and not changed: a pick is made with the operations above, and it is taken back as the next part describes. A plan that is applied with `applyPlan` is no pick, so it leaves the picks as they are, also where it changes a picked setting in the current definitions.

### Taking the picks back

`resetPicks()` takes all picks back, which is what a Reset action of a screen calls:

```swift
let current = try await store.resetPicks()
```

Every service then has the settings that it would have without any pick, and the picks are gone for the next launch as well.

### Picks and plans

A pick and a plan that is applied with `applyPlan` are kept apart:

- A plan that is applied is not remembered. It changes a picked setting as it changes any other, until the app ends, and the pick counts again at the next launch.
- A pick remembers the picked setting only. A setting that was not picked is what the document and its default plan give at the next launch, also when a plan had changed it before.
- `resetPicks()` takes back the picks only. What a plan gave to a service stays.
- A plan that code applies right after it created the store is applied after the picks of that launch, so the plan counts for the services that it names.

### A pick that fails

A pick is saved before it takes effect, so a pick that fails changes nothing:

```swift
do {
    try await store.pickDefaultScenario(scenarioID, for: serviceID)
} catch let missing as ServiceNotFound {
    // No service of the current definitions has the identifier.
    print(missing)
} catch let missing as ScenarioNotFound {
    // The service has no scenario with the identifier. Only one of its own scenarios can be picked.
    print(missing)
} catch let failure as StorageFailure {
    // The pick could not be saved. The failure says why.
    print(failure)
}
```

```text
No service has the identifier svc-gone.
The service has no scenario with the identifier scn-gone.
```

`pickPlan` fails with a `PlanNotFound` for a plan that the current definitions do not hold, as `applyPlan` does.

## Showing the screens

`MockeyReduxUI` has the screens on which a person chooses how the services answer. `MockeyView` is the one public type of the module: a SwiftUI view for a definition store. Create it for the store that the engine of the app uses, so that a choice on a screen counts for the requests that the engine is handed afterwards:

```swift
import MockeyReduxLib
import MockeyReduxUI
import SwiftUI

struct DebugMenu: View {
    let store: DefinitionStore
    @State private var showsMockey = false

    var body: some View {
        Button("Mock Services") {
            showsMockey = true
        }
        .sheet(isPresented: $showsMockey) {
            MockeyView(store: store)
        }
    }
}
```

The app decides where the view is shown:

- The usual way is to present the view over the content of the app, in a sheet or in a full-screen cover. The first screen of each tab then has a Done button that closes the view.
- The view can also be a part of the content of the app, such as the content of a tab. It has no Done button then, and it brings its own tab bar with it.
- The view cannot be pushed onto a navigation stack of the app, because it has navigation stacks of its own. A link that has the view as its destination shows nothing.

The view has three tabs:

- **Services** lists the services of the current definitions, and its search field finds a service by its name, its URLs, and its tags. A service opens its settings, on which a person picks the response mode, the default scenario, and the delay of that service.
- **Plans** lists the plans with their items. A person applies a plan or picks it, and the screen then shows the report of the plan.
- **Picks** lists the services that have picks, with what is picked for each, and it takes all picks back. The tab shows the number of those services as its badge.

A setting that a person chooses on a screen is a pick, as "Picking a setting" describes, so it is remembered. A plan that a person picks is remembered as well, and a plan that a person applies is not, as "How long a plan lasts" describes. The screens change the store in no other way, and showing them changes nothing.

### When the screens read the store

A store sends no notification of a change, so the screens show the store as they last read it. They read it at these times:

- When the view appears
- When a tab is selected
- When the app becomes active again
- When a person pulls down on a list
- After every pick, plan, and reset of the screens

A change that the app makes in code while the screens are shown, such as an import, shows with the next of those readings. A screen of a service that the current definitions no longer hold goes away then.

### How the screens look

The screens are made of the standard components of SwiftUI with the fonts of the system, so they follow the text size, the appearance, and the accessibility settings of the device. On iOS 26 and later, their controls have Liquid Glass: the bars and the standard controls get it from the system, and the buttons of the screens have the glass button styles. On iOS 18, the buttons have the bordered button styles.

The controls have the tint of the package and not the accent color of the app. The texts of the screens are in English, whatever the language of the app is, and the content of each screen lays out from left to right. The bars of the system, such as the tab bar and the navigation bar, follow the language and the direction of the app.

### The store of the view

The view keeps the store that it was created for. A view that is created again at the same place with another store still shows the first one. To show another store, give the view an identity of that store:

```swift
MockeyView(store: store)
    .id(ObjectIdentifier(store))
```

## Development

Run the commands from the repository root. The first three build the package, run its tests, and lint its sources on the Mac:

```shell
swift build
swift test
swiftlint lint --strict Sources Tests Package.swift
```

On the Mac, `swift build` and `swift test` cover the engine only. The sources of `MockeyReduxUI` and of its tests are compiled for iOS only, so the Mac compiles both without declarations and runs no test of that module. The next three build the package for iOS, and run the tests of `MockeyReduxUI` on an iOS Simulator:

```shell
xcodebuild build -scheme "MockeyReduxKit-Package" -destination "generic/platform=iOS Simulator" -skipPackagePluginValidation
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 16,OS=18.6" -only-testing:MockeyReduxUITests -skipPackagePluginValidation
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" -only-testing:MockeyReduxUITests -skipPackagePluginValidation
```

The first test command runs on iOS 18, the oldest version that the package supports and one without Liquid Glass. The second one runs on an iOS with Liquid Glass. Each names a simulator that must be installed on the Mac: `xcrun simctl list devices available` lists the ones that are, and another simulator with the same version of iOS works as well. The option `-skipPackagePluginValidation` lets the build run the SwiftLint plugin without the validation at which `xcodebuild` stops otherwise.

The package is for iOS only. A Mac only builds it and runs its tests. The work is planned as OpenSpec changes in the directory `openspec`.

## License

The project is licensed under GPL-2.0-or-later, see [LICENSE](LICENSE).

GPL-2.0-or-later also covers an app that links the package and is distributed. The package is therefore meant for debug and test builds of an app.
