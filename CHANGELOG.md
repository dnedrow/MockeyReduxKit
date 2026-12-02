# Changelog

All notable changes to MockeyReduxKit are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0-alpha.6] - 2026-12-01

This pre-release renames the library product and the module of the engine to `DeviceMockeyLib`. An app that names the product `MockeyReduxLib` in its dependencies or imports that module has to write the new name in its place, and nothing else changes for it. An app that imports `MockeyReduxKit` and no other module of the package needs no change.

### Changed

- **Breaking:** The library product and the module of the engine are named `DeviceMockeyLib`, where they were named `MockeyReduxLib`. An app names the product `DeviceMockeyLib` in its dependencies, and it writes `import DeviceMockeyLib` where it wrote `import MockeyReduxLib`. An app that imports `MockeyReduxKit` needs no change. Xcode derives the scheme `DeviceMockeyLib` in the place of `MockeyReduxLib`.

## [1.0.0-alpha.5] - 2026-12-01

This pre-release renames the library product and the module of the screens to `DeviceMockey`. An app that names the product `MockeyReduxUI` in its dependencies or imports that module has to write the new name in its place, and nothing else changes for it. An app that imports `MockeyReduxKit` needs no change, and neither does an app that uses `MockeyReduxLib` alone.

### Changed

- **Breaking:** The library product and the module of the screens are named `DeviceMockey`, where they were named `MockeyReduxUI`. An app names the product `DeviceMockey` in its dependencies, and it writes `import DeviceMockey` where it wrote `import MockeyReduxUI`. An app that imports `MockeyReduxKit` needs no change. Xcode derives the scheme `DeviceMockey` in the place of `MockeyReduxUI`.

## [1.0.0-alpha.4] - 2026-12-01

This pre-release adds SwiftUI screens that an app can show. `MockeyView` lists the services, the plans, and the picks of a definition store, and a person chooses on it how each service answers. The package now requires iOS 18 or later, so an app with an earlier deployment target cannot use this release, and every other app needs no change.

### Added

- **Screens:** `MockeyView` of `MockeyReduxUI` shows the services, the plans, and the picks of a definition store in three tabs. On its screens, a person picks the response mode, the default scenario, and the delay of a service, applies or picks a plan, and takes all picks back. An app creates the view for its store and presents it, such as in a sheet. The screens are SwiftUI with the standard components of the system, their texts are English, and their controls have Liquid Glass on iOS 26 and later. `README.md` describes them under "Showing the screens".
- **Reading the picks:** `picks` of `DefinitionStore` states what is picked. `settings` of `Picks` has an entry for each service that has a pick, under the identifier of that service, and `defaultScenarioID`, `responseMode`, and `delayMillis` of `PickedSettings` are each `nil` unless that setting was picked. The picks can be read and not changed, and a plan that is applied with `applyPlan(_:)` or `applyPlan(named:)` leaves them as they are.
- **Lookups:** Five lookups of the engine are public: `service(_:)` and `defaultPlan` of `Definitions`, and `defaultScenario`, `errorScenario`, and `effectiveResponseMode` of `Service`. They state what the engine works out from the definitions, such as that the first scenario is the default scenario of a service that designates none, and that a service without scenarios is handled in proxy mode.

### Changed

- **Breaking:** The package requires iOS 18 or later, where it required iOS 15. An app with an earlier deployment target can no longer use the package, and that holds for `MockeyReduxLib` alone as well. Such an app stays on 1.0.0-alpha.3.

## [1.0.0-alpha.3] - 2026-11-30

This pre-release adds picks. A pick gives one service another default scenario, response mode, or delay, and the store remembers it, so it is still there when the app starts the next time. An app that supplies custom storage has to add two methods to it, and every other app needs no change.

### Added

- **Picks:** `pickDefaultScenario(_:for:)`, `pickResponseMode(_:for:)`, and `pickDelay(milliseconds:for:)` of `DefinitionStore` give one service another default scenario, response mode, or delay, and `pickPlan(_:)` and `pickPlan(named:)` pick the settings of a plan. A pick is remembered: with file storage, it counts again when the app starts the next time, after the default plan. A pick that names no service, or no scenario of its service, is a `ServiceNotFound` or a `ScenarioNotFound` error.
- **Taking picks back:** `resetPicks()` takes all picks back, which is what a Reset action calls. It leaves what a plan gave to services. An import drops the picks as well.
- **Picks and plans:** A plan that is applied with `applyPlan(_:)` or `applyPlan(named:)` is still not saved. It changes a picked setting until the app ends, and the pick counts again at the next launch.
- **Record of picks:** `FileDefinitionStorage` keeps the picks in a second file beside the definitions document, and `pickRecordURL` states that file. The file of the document is never written for a pick. A record that cannot be read, or that was made for other definitions, gives a start without picks. Picks that an import dropped stay dropped: an import removes a record that was left behind for its document, such as after an import that was cut off, before it saves the definitions, and it fails when it cannot.

### Changed

- **Breaking:** `DefinitionStorage` has two more requirements, `loadPickRecord()` and `savePickRecord(_:)`, with which the storage keeps the record of picks. Custom storage does not compile until it has both. The record is bytes that the storage keeps and gives back as they are, and `nil` means to keep no record. Custom storage that keeps the bytes in a property needs no more than this:

  ```swift
  private var pickRecord: Data?

  func loadPickRecord() -> Data? {
      pickRecord
  }

  mutating func savePickRecord(_ record: Data?) {
      pickRecord = record
  }
  ```

## [1.0.0-alpha.2] - 2026-11-30

This pre-release splits the package into three library products. The engine has a module of its own, a module for the user interface is new, and `MockeyReduxKit` re-exports both, so an app that imports `MockeyReduxKit` needs no change.

### Added

- Two more library products. `MockeyReduxLib` holds the engine, so that an app can depend on the engine alone. `MockeyReduxUI` depends on it and is meant for SwiftUI screens that an app can show; it has no API yet.

### Changed

- The engine moved from the module `MockeyReduxKit` into the new module `MockeyReduxLib`. `MockeyReduxKit` is now an umbrella module that re-exports `MockeyReduxLib` and `MockeyReduxUI`, so an app that imports `MockeyReduxKit` has the same API as before.
- The manifest names the package `MockeyReduxKit`, where it named it `Mockey Redux Kit`. Xcode derives the schemes `MockeyReduxKit`, `MockeyReduxKit-Package`, `MockeyReduxLib`, and `MockeyReduxUI` from the package, in the place of the one scheme `Mockey Redux Kit`.

## [1.0.0-alpha.1] - 2026-11-30

This is the first pre-release of MockeyReduxKit. It takes in a definitions document that a [Mockey Redux](https://github.com/dnedrow/MockeyRedux) server exported, keeps the definitions, applies their plans, and answers a request that an app hands to it. It requires iOS 15 or later and Swift tools 6.4.

As an alpha, the package does not yet intercept the requests of an app by itself, it forwards no request to a real service, and its API can still change before 1.0.0. `README.md` shows how to use everything in the list below.

### Added

- **Definitions:** The model of what Mockey Redux defines, which is `Definitions` with its services, scenarios, plans, twist configurations, and settings. Every value is immutable, `Hashable`, and `Sendable`.
- **Definitions documents:** `DefinitionsDocument` reads a definitions document of the format version 1, and it writes definitions as such a document. The reader is as strict as the one of Mockey Redux, and a `DocumentFault` names the member that a refused document got wrong.
- **Importing:** `DefinitionStore` holds the current definitions. `importDocument(_:)` puts the definitions of a document in the place of all definitions from before, and a document that is refused changes nothing.
- **Storage:** `FileDefinitionStorage` keeps the imported definitions in one file from one launch of an app to the next, and it replaces that file in one step. `InMemoryDefinitionStorage` keeps them in memory, which suits UI tests. An app can also supply a `DefinitionStorage` of its own.
- **Answering requests:** `MockeyEngine` answers a `MockRequest` in process, with the current definitions of a store, and gives a `HandledRequest`. It opens no network connection and no listener, and any number of tasks can use one engine at the same time.
- **Routing:** A request reaches a service through one of the real URLs of that service, or through its mock URL pattern when the pattern is an absolute URL. The twist configuration that is enabled rewrites the target of the request first.
- **Scenarios:** A service in static mode answers with its default scenario. A service in dynamic mode answers with the scenario that matches the request best, by its text criterion or by its rule set. When no scenario matches, the error scenario of the service answers, or else the universal error scenario, or else the engine itself with the status 404.
- **Delays:** A response waits for the delay of its scenario, or else for the delay of its service, and the wait holds up no other request. A wait that is canceled ends with a `CancellationError`.
- **Requests that the engine does not answer:** For a service in proxy mode, a service without scenarios, and a URL that no service matches, the result names the URL that the request is meant for. The app decides what becomes of such a request.
- **Plans:** `applyPlan(_:)` and `applyPlan(named:)` of `DefinitionStore` apply a plan of the current definitions, which puts the services that the plan names into the state of the plan. A `PlanApplyReport` names what the plan could not apply, and a plan that does not exist is a `PlanNotFound` error.
- **Default plan:** A store applies the default plan of its definitions at every launch and after every import. Nothing of a plan is saved, so a plan lasts until another plan changes its services, until a document is imported, or until the app ends.

[Unreleased]: https://github.com/dnedrow/MockeyReduxKit/compare/v1.0.0-alpha.6...HEAD
[1.0.0-alpha.6]: https://github.com/dnedrow/MockeyReduxKit/compare/v1.0.0-alpha.5...v1.0.0-alpha.6
[1.0.0-alpha.5]: https://github.com/dnedrow/MockeyReduxKit/compare/v1.0.0-alpha.4...v1.0.0-alpha.5
[1.0.0-alpha.4]: https://github.com/dnedrow/MockeyReduxKit/compare/v1.0.0-alpha.3...v1.0.0-alpha.4
[1.0.0-alpha.3]: https://github.com/dnedrow/MockeyReduxKit/compare/v1.0.0-alpha.2...v1.0.0-alpha.3
[1.0.0-alpha.2]: https://github.com/dnedrow/MockeyReduxKit/compare/v1.0.0-alpha.1...v1.0.0-alpha.2
[1.0.0-alpha.1]: https://github.com/dnedrow/MockeyReduxKit/releases/tag/v1.0.0-alpha.1
