# Proposal

## Why

The owner wants the engine of the package to be offered under the name `DeviceMockeyLib`, as the screens are offered under the name `DeviceMockey` since 1.0.0-alpha.5. Today the library product of the engine, its target, and its module are all named `MockeyReduxLib`, so an app that shows the screens imports `DeviceMockey` and `MockeyReduxLib`. Every release so far is a pre-release, so a new name costs least now: the API can still change before 1.0.0.

## What Changes

- **BREAKING**: Rename the library product `MockeyReduxLib` to `DeviceMockeyLib`. An app or another package names `DeviceMockeyLib` in its dependencies where it named `MockeyReduxLib`.
- **BREAKING**: Rename the target, and with it the module, to `DeviceMockeyLib`. An app writes `import DeviceMockeyLib` where it wrote `import MockeyReduxLib`. A product keeps the name of the module that it gives an app, which is the rule of the specification `library-products`.
- Remove the old name altogether. The owner asked for the same thing that the last change did for the screens, so the package gets no second product with the old name, and no module that re-exports the new one under it.
- Keep what an app that imports `MockeyReduxKit` has. The umbrella module re-exports `DeviceMockeyLib` in the place of `MockeyReduxLib`, so such an app needs no change. The test of the umbrella module, which the last change added, holds that.
- Move the sources to `Sources/DeviceMockeyLib`, and rename the test target to `DeviceMockeyLibTests` under `Tests/DeviceMockeyLibTests`, with its fixture documents. The folders and the test target follow the module, as they do for the screens.
- Import `DeviceMockeyLib` in the sources and in the tests of the screens, which use the types of the engine.
- Leave everything else as it is: the name of the package and of its repository, the products `MockeyReduxKit` and `DeviceMockey`, the public API of the engine, the definitions document, and what storage keeps.
- State the new name in the specification `library-products`, whose three requirements name the module of the engine.
- Say `DeviceMockeyLib` in `README.md`, `AGENTS.md`, and `.github/copilot-instructions.md`, and list the rename as a breaking change in `CHANGELOG.md`. The released sections of the changelog and the archived changes keep the old name, because they describe what was released under it.

## Capabilities

### New Capabilities

None. The capability `library-products` exists, and it states the names of the library products.

### Modified Capabilities

- `library-products`: The three requirements name the product and the module of the engine `DeviceMockeyLib` where they name them `MockeyReduxLib`. That changes the list of the library products, the scenarios of an app that uses the engine alone and of an app that shows the screens, and what an app gets from the umbrella module.

## Impact

- **Apps**: An app that names the product `MockeyReduxLib` in its dependencies, or that imports the module, names `DeviceMockeyLib` in both places, which is **BREAKING**. That is every app that does not import the umbrella module: an app that uses the engine alone, and an app that shows the screens with `import DeviceMockey`, because it creates the definition store of the engine. An app that depends on `MockeyReduxKit` and imports it needs no change.
- **Public API**: Does not change. No type, function, or property of the engine has another name, and `MockeyView` takes the same definition store.
- **`Package.swift`**: The product, the target, and the test target of the engine get their new names, and the targets of the screens and of the umbrella module depend on `DeviceMockeyLib`. The package gets no new dependency, and the platform stays iOS 18.
- **Folders**: `Sources/MockeyReduxLib` becomes `Sources/DeviceMockeyLib` with its 55 files, and `Tests/MockeyReduxLibTests` becomes `Tests/DeviceMockeyLibTests` with its 78 Swift files and its 4 fixture files. The files move with their history.
- **Sources**: No source file of the engine names its module, so none changes but its place. `Sources/MockeyReduxKit/MockeyReduxKit.swift` re-exports `DeviceMockeyLib`. The files that import the module import `DeviceMockeyLib`: 76 tests of the engine, 16 sources of the screens, and 11 tests of the screens.
- **Build and tests**: No command changes, because none names the module of the engine or its test target. Xcode derives the scheme `DeviceMockeyLib` in the place of `MockeyReduxLib`, and the scheme `MockeyReduxKit-Package` stays.
- **Engine, screens, document format, and stored files**: Do not change. The name of the module is in no text that the engine makes and in no file that storage writes.
- **Documentation**: `README.md`, `AGENTS.md`, and `.github/copilot-instructions.md` name the module, its folder, its test target, and the folder of the test target in 10 lines. `CHANGELOG.md` gets an entry under "Unreleased".
- **Specifications**: `library-products` changes in its three requirements. The other 13 specifications do not change.
- **Release**: The change tags no version. Its entry waits under "Unreleased" until the owner releases the next one.
