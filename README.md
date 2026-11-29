# MockeyReduxKit

MockeyReduxKit is a Swift package for iOS that works with the definitions of [Mockey Redux](https://github.com/dnedrow/MockeyRedux), the mock server for HTTP services: its services, scenarios, plans, and twist configurations. The package is meant to become an embedded mock engine, which answers an app's own HTTP requests on the device.

So far, the package takes in a definitions document that a Mockey Redux server exported, and it keeps the definitions. Nothing answers a request yet.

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
