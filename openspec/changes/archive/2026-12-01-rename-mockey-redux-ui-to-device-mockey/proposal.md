# Proposal

## Why

The owner wants the screens of the package to be offered under the name `DeviceMockey`. Today the library product, its target, and its module are all named `MockeyReduxUI`. The module got its API with 1.0.0-alpha.4, so a new name is cheapest now: one pre-release has shown screens under the old name, and the API can still change before 1.0.0.

## What Changes

- **BREAKING**: Rename the library product `MockeyReduxUI` to `DeviceMockey`. An app or another package names `DeviceMockey` in its dependencies where it named `MockeyReduxUI`.
- **BREAKING**: Rename the target, and with it the module, to `DeviceMockey`. An app writes `import DeviceMockey` where it wrote `import MockeyReduxUI`. A product keeps the name of the module that it gives an app, which is the rule of the package today.
- Remove the old name altogether, by decision of the owner. The package gets no second product with the old name, and no module that re-exports the new one under it.
- Keep what an app that imports `MockeyReduxKit` has. The umbrella module re-exports `DeviceMockey` in the place of `MockeyReduxUI`, so such an app needs no change. A test holds that from now on, because no test imports the umbrella module today.
- Move the sources to `Sources/DeviceMockey`, and rename the test target to `DeviceMockeyTests` under `Tests/DeviceMockeyTests`. The folders and the test target follow the module, as they do today.
- Leave everything else as it is: the name of the package and of its repository, the products `MockeyReduxKit` and `MockeyReduxLib`, the view `MockeyView` with its API, and what the screens show and do.
- State in a specification which library products the package offers and which module each one gives an app. No specification states that today.
- Say `DeviceMockey` in `README.md`, `AGENTS.md`, and `.github/copilot-instructions.md`, and list the rename as a breaking change in `CHANGELOG.md`. The released sections of the changelog and the archived changes keep the old name, because they describe what was released under it.

## Capabilities

### New Capabilities

- `library-products`: The library products of the package: which products an app can depend on, which module each product gives the app to import, and what an app gets from the umbrella module.

### Modified Capabilities

None. The specifications of the screens speak of the package and of the module without a name, so no requirement of them changes.

## Impact

- **Apps**: An app that depends on the product `MockeyReduxUI`, or that imports the module, names `DeviceMockey` in both places, which is **BREAKING**. An app that depends on `MockeyReduxKit` and imports it needs no change, and neither does an app that uses `MockeyReduxLib` alone.
- **Public API**: Does not change. `MockeyView`, its initializer, and its `body` are the public API of `DeviceMockey`, as they are the public API of `MockeyReduxUI` today.
- **`Package.swift`**: The product, the target, and the test target get their new names. The test target also depends on `MockeyReduxKit`, for the test of the umbrella module. The package gets no new dependency, and the platform stays iOS 18.
- **Folders**: `Sources/MockeyReduxUI` becomes `Sources/DeviceMockey` with its 22 files, and `Tests/MockeyReduxUITests` becomes `Tests/DeviceMockeyTests` with its 13 files. The files move with their history.
- **Sources**: `Sources/MockeyReduxKit/MockeyReduxKit.swift` re-exports `DeviceMockey`. No source file of the screens names the module, so none changes but its place. Each of the 13 test files imports `DeviceMockey`.
- **Build and tests**: The commands stay as they are, with `-only-testing:DeviceMockeyTests` in the place of `-only-testing:MockeyReduxUITests`. Xcode derives the scheme `DeviceMockey` in the place of `MockeyReduxUI`, and the scheme `MockeyReduxKit-Package` stays.
- **Screens, engine, document format, and stored files**: Do not change. The name of the module is in no text that the screens show, in no key that is stored, and in no identifier.
- **Documentation**: `README.md`, `AGENTS.md`, and `.github/copilot-instructions.md` name the module, its folders, its test target, and the test commands in 25 lines. `CHANGELOG.md` gets an entry under "Unreleased".
- **Specifications**: `library-products` is a new main specification. The 13 specifications that exist do not change.
- **Release**: The change tags no version. Its entry waits under "Unreleased" until the owner releases the next one.
