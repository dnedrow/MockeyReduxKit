# Agent Instructions

## Project Overview

MockeyReduxKit is a Swift package for iOS. It is meant to become an embedded mock engine: it answers an app's own HTTP requests on the device, from the definitions that Mockey Redux manages.

- The package has three library targets and two test targets. `MockeyReduxLib`, under `Sources/MockeyReduxLib`, is the engine. `MockeyReduxUI`, under `Sources/MockeyReduxUI`, depends on the engine and has the SwiftUI screens that an app can show; `MockeyView` is its one public type. `MockeyReduxKit`, under `Sources/MockeyReduxKit`, is the umbrella module: it re-exports the other two and has no code of its own. `MockeyReduxLibTests`, under `Tests/MockeyReduxLibTests`, tests the engine, and `MockeyReduxUITests`, under `Tests/MockeyReduxUITests`, tests the screens. There is no Xcode project.
- The package and its repository are named MockeyReduxKit. Each library target is also a library product and a module of the same name, which is what an app imports.
- The library is for iOS only. It is not used on macOS: a Mac only builds the package and runs its tests.
- The definitions and their document format come from Mockey Redux (`mockey-kt`, <https://github.com/dnedrow/MockeyRedux>), which is the reference for what they mean.
- The project is licensed under GPL-2.0-or-later.

## Development Conventions

- The package uses Swift tools version 6.4. Keep the `ApproachableConcurrency` upcoming feature on every target.
- Put the code and the public API of the engine in `Sources/MockeyReduxLib`, and its tests in `Tests/MockeyReduxLibTests`. Put user interface code in `Sources/MockeyReduxUI`, and the tests of the screens in `Tests/MockeyReduxUITests`. Put no code in `Sources/MockeyReduxKit`, which only re-exports the other two modules.
- Use Swift Testing (`import Testing`, `@Test`, and `#expect`) for tests, not XCTest.
- In `MockeyReduxUI`, state every color, font, spacing value, symbol name, and button style in `Style/Style.swift`, and every text that a screen shows in `Texts/Texts.swift`. A screen names a role of the style and a text of `Texts`, and it states no value of its own. Map a route to its screen in `Navigation/RouteDestinations.swift` only.
- Keep `MockeyView`, its initializer, and its `body` the only public declarations of `MockeyReduxUI`.
- Do not add features or code paths for macOS.
- Wrap every source file of `MockeyReduxUI` and of `MockeyReduxUITests` in `#if os(iOS)`, and put nothing in an `#else`. A Mac builds the package for macOS, where the screens do not compile, so it compiles both targets without declarations. The condition names the one platform of the library: it is not a code path for another one.
- Change dependencies and plugins in `Package.swift`, and commit the update of `Package.resolved` with them.
- Treat strict SwiftLint as a required check. SwiftLint runs as a build-tool plugin on the library targets, and `.swiftlint.baseline` is empty: fix a violation instead of adding it to the baseline.
- Use the names of `mockey-kt` for what it defines: definitions, service, scenario, plan, twist configuration, and rule set. "Rules" are rule sets, never the definitions as a whole.
- Treat "storage" as a mass noun. Write file storage for `FileDefinitionStorage`, in-memory storage for `InMemoryDefinitionStorage`, and custom storage for a `DefinitionStorage` that an app supplies. Do not write "a storage" or "storages".
- Write code, comments, documentation, and commit messages in American English.
- All documentation, including [DocC](https://www.swift.org/documentation/docc/), Markdown files, etc., should be written with a conversational tone, proper grammar, and correct spelling. Avoid using the first person in documentation. Documentation should be targeted at mid-level developers.
- 
## Validation

Run the smallest applicable check for a change, from the repository root:

```shell
swift build
swift test
swift test --filter <name of a test or a suite>
swiftlint lint --strict Sources Tests Package.swift
```

`swift build` and `swift test` run on the Mac, where `MockeyReduxUI` and `MockeyReduxUITests` compile without declarations. They check the engine only: a Mac parses the code of the screens and goes no further, so `swift build` finds a syntax error in a screen and nothing else, and `swift test` runs no test of the screens. Validate a change to `MockeyReduxUI` or to `MockeyReduxUITests` with `xcodebuild`, which builds the package for iOS and runs the tests of the screens on an iOS Simulator:

```shell
xcodebuild build -scheme "MockeyReduxKit-Package" -destination "generic/platform=iOS Simulator" -skipPackagePluginValidation
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 16,OS=18.6" -only-testing:MockeyReduxUITests -skipPackagePluginValidation
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" -only-testing:MockeyReduxUITests -skipPackagePluginValidation
```

The first test command runs on iOS 18, which has no Liquid Glass, and the second one on an iOS that has Liquid Glass. Each names a simulator that must be installed on the Mac: `xcrun simctl list devices available` lists the ones that are. The option `-skipPackagePluginValidation` lets the build run the SwiftLint plugin without the validation at which `xcodebuild` stops otherwise.

The lint workflow of GitHub Actions runs SwiftLint in strict mode on pushes to `main` and on pull requests.

## OpenSpec

Implementation work tracked by OpenSpec belongs in the active change under `openspec/changes/`. Read the change artifacts before implementing tasks, update the task checkbox only after the behavior is complete, and use the OpenSpec validation commands when appropriate.

## Commits

Conventional Commits are required. Every commit message MUST follow the [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/) format:

```text
<type>[(<scope>)][!]: <description>

[body]

[footers]
```

- Use one of these types: `ai`, `feat`, `fix`, `docs`, `test`, `refactor`, `perf`, `build`, `ci`, `chore`, `style`, or `revert`.
- A scope is optional. When one helps, name the area of the change in lower case, such as `document`, `storage`, `openspec`, or `build`.
- Write the description in the imperative mood, and do not end it with a period.
- Mark a breaking change with `!` before the colon, and explain it in a `BREAKING CHANGE:` footer.
- Do not create a commit whose message does not follow the format. Reword such a message before it is pushed.

Examples:

```text
feat(document): read a definitions document
fix(storage): keep the old file when a save fails
test(document): cover the format version
docs: describe file storage and in-memory storage in the README
build: declare iOS as the platform of the package
chore(openspec): archive the ingest-definitions-document change
feat(storage)!: make the storage port asynchronous
```
