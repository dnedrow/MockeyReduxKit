# MockeyReduxKit Copilot Instructions

## Project shape

- This repository is a Swift Package Manager library. There is no Xcode project or application target.
- The library is for iOS only, and `Package.swift` declares iOS 18 as its platform. A Mac only builds the package and runs its tests.
- The package has three public library targets, which are also its library products. `MockeyReduxLib` under `Sources/MockeyReduxLib` is the engine. `MockeyReduxUI` under `Sources/MockeyReduxUI` depends on the engine and has the SwiftUI screens that an app can show; `MockeyView` is its one public type. `MockeyReduxKit` under `Sources/MockeyReduxKit` is the umbrella module, which re-exports the other two with `@_exported import` and has no code of its own. The package and its repository are named MockeyReduxKit as well.
- The package has two Swift Testing test targets. `MockeyReduxLibTests` under `Tests/MockeyReduxLibTests` depends on `MockeyReduxLib` and tests the engine. `MockeyReduxUITests` under `Tests/MockeyReduxUITests` depends on `MockeyReduxUI` and `MockeyReduxLib` and tests the screens.
- Every source file of `MockeyReduxUI` and of `MockeyReduxUITests` is wrapped in `#if os(iOS)` and has nothing in an `#else`. A Mac builds the package for macOS, where the screens do not compile, so it compiles both targets without declarations.
- The package uses Swift tools version 6.4 and enables the `ApproachableConcurrency` upcoming feature for every target.
- SwiftLint is integrated as a SwiftPM build-tool plugin on the library targets. The dependency is `SimplyDanny/SwiftLintPlugins`, pinned to version `0.65.1` in `Package.resolved`.

## Build, test, and lint

Run commands from the repository root:

```bash
# Build the package
swift build

# Run all tests
swift test

# Run one Swift Testing test by name
swift test --filter tagsAreNormalized

# Lint tracked Swift sources with the same strictness used in CI
swiftlint lint --strict Sources Tests Package.swift
```

`swift build` and `swift test` run on the Mac and check the engine only. `MockeyReduxUI` and `MockeyReduxUITests` compile without declarations there: a Mac parses the code of the screens and goes no further, so `swift build` finds a syntax error in a screen and nothing else, and `swift test` runs no test of the screens. Validate a change to `MockeyReduxUI` or to `MockeyReduxUITests` with `xcodebuild`, which builds the package for iOS and runs the tests of the screens on an iOS Simulator:

```bash
# Build the package for iOS
xcodebuild build -scheme "MockeyReduxKit-Package" -destination "generic/platform=iOS Simulator" -skipPackagePluginValidation

# Run the tests of the screens on iOS 18, which has no Liquid Glass
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 16,OS=18.6" -only-testing:MockeyReduxUITests -skipPackagePluginValidation

# Run the tests of the screens on an iOS that has Liquid Glass
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" -only-testing:MockeyReduxUITests -skipPackagePluginValidation
```

Each test command names a simulator that must be installed on the Mac: `xcrun simctl list devices available` lists the ones that are. The option `-skipPackagePluginValidation` lets the build run the SwiftLint plugin without the validation at which `xcodebuild` stops otherwise.

GitHub Actions runs on pushes to `main`, pull requests, and manual dispatch. The lint workflow runs on `macos-latest` with:

```bash
brew install swiftlint
swiftlint --strict --reporter sarif > swiftlint.sarif
```

Keep generated SwiftPM output under `.build/`; it is ignored by Git and should not be included in targeted local lint paths.

## Code and test conventions

- Add the implementation and the public API of the engine under `Sources/MockeyReduxLib`, and user interface code under `Sources/MockeyReduxUI`; add the tests of the engine under `Tests/MockeyReduxLibTests`, and the tests of the screens under `Tests/MockeyReduxUITests`. Add no code under `Sources/MockeyReduxKit`, which only re-exports the other two modules.
- Wrap every source file of `MockeyReduxUI` and of `MockeyReduxUITests` in `#if os(iOS)`, and put nothing in an `#else`. The condition names the one platform of the library: it is not a code path for another one.
- Use Swift Testing (`import Testing`, `@Test`, and `#expect`) rather than XCTest for new tests.
- In `MockeyReduxUI`, state every color, font, spacing value, symbol name, and button style in `Style/Style.swift`, and every text that a screen shows in `Texts/Texts.swift`. A screen names a role of the style and a text of `Texts`, and it states no value of its own. Map a route to its screen in `Navigation/RouteDestinations.swift` only.
- Keep `MockeyView`, its initializer, and its `body` the only public declarations of `MockeyReduxUI`.
- Preserve the package’s concurrency settings when adding targets or moving code: every target currently opts into `ApproachableConcurrency`.
- Keep package dependency and plugin changes in `Package.swift`, and commit the corresponding lockfile update in `Package.resolved`.
- Treat strict SwiftLint as a required check. The checked-in `.swiftlint.baseline` is empty, so new violations should be fixed rather than added to a baseline.
