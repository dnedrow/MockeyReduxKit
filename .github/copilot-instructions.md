# MockeyReduxKit Copilot Instructions

## Project shape

- This repository is a Swift Package Manager library. There is no Xcode project or application target.
- The library is for iOS only, and `Package.swift` declares iOS 15 as its platform. A Mac only builds the package and runs its tests.
- The public library target is `MockeyReduxKit` under `Sources/MockeyReduxKit`.
- `MockeyReduxKitTests` under `Tests/MockeyReduxKitTests` is a Swift Testing test target that depends on the library.
- The package uses Swift tools version 6.4 and enables the `ApproachableConcurrency` upcoming feature for both library and test targets.
- SwiftLint is integrated as a SwiftPM build-tool plugin on the library target. The dependency is `SimplyDanny/SwiftLintPlugins`, pinned to version `0.65.1` in `Package.resolved`.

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
swiftlint lint --strict Sources/MockeyReduxKit Tests/MockeyReduxKitTests Package.swift
```

GitHub Actions runs on pushes to `main`, pull requests, and manual dispatch. The lint workflow runs on `macos-latest` with:

```bash
brew install swiftlint
swiftlint --strict --reporter sarif > swiftlint.sarif
```

Keep generated SwiftPM output under `.build/`; it is ignored by Git and should not be included in targeted local lint paths.

## Code and test conventions

- Add library implementation and public API under `Sources/MockeyReduxKit`; add package tests under `Tests/MockeyReduxKitTests`.
- Use Swift Testing (`import Testing`, `@Test`, and `#expect`) rather than XCTest for new tests.
- Preserve the package’s concurrency settings when adding targets or moving code: both the library and test target currently opt into `ApproachableConcurrency`.
- Keep package dependency and plugin changes in `Package.swift`, and commit the corresponding lockfile update in `Package.resolved`.
- Treat strict SwiftLint as a required check. The checked-in `.swiftlint.baseline` is empty, so new violations should be fixed rather than added to a baseline.
