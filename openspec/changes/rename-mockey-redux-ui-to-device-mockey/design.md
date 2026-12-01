# Design

## Context

See `proposal.md` for the motivation. The package has three library products, and each is made of one target with the same name. The product, the target, and the module that an app imports therefore share one name, and `Package.swift` states it once: the string constant `"MockeyReduxUI"` names the product, the target, and the dependency of two other targets, and `"MockeyReduxUITests"` names the test target.

These places name the module today, outside the released sections of `CHANGELOG.md` and the archive of OpenSpec:

| Where | What |
|---|---|
| `Package.swift` | The two string constants, and the properties `mockeyReduxUI` of `Product`, `Target`, `Target.Tests`, `Target.Dependency`, `String`, and `String.Tests` |
| `Sources/MockeyReduxKit/MockeyReduxKit.swift` | `@_exported import MockeyReduxUI` |
| `Sources/MockeyReduxUI` | The folder of 22 files. No file in it names the module. |
| `Tests/MockeyReduxUITests` | The folder of 13 files. Twelve have `@testable import MockeyReduxUI`, and `ReadmeTests.swift` has `import MockeyReduxUI` and a comment that names the module. |
| `README.md` | 7 lines |
| `AGENTS.md` | 8 lines |
| `.github/copilot-instructions.md` | 10 lines |

These facts shape the design:

- The sources of the screens turn no name of the module or of a type into text at run time. They store no key, set no identifier, and log nothing under a name. A new name of the module therefore changes nothing that runs.
- No main specification names a product or a module. The specifications of the screens say "the package" and "the module".
- No test imports `MockeyReduxKit`. `README.md` says that its examples work the same way with `import MockeyReduxKit`, and nothing holds that sentence.
- `.swiftlint.yml` and the lint workflow name `Sources` and `Tests`, and no folder below them. `.swiftlint.baseline` is empty.
- Xcode derives the schemes `MockeyReduxKit`, `MockeyReduxKit-Package`, `MockeyReduxLib`, and `MockeyReduxUI` from the package.

A probe with a throwaway package, outside the repository, answered two questions about the tools:

- A source file sees a type of another module only through its own imports. A test file that imported only an umbrella module failed with `cannot find … in scope` as soon as the umbrella module lost a re-export, also when another file of the same test target imported the module directly.
- An incremental build of the same change reported success. Only a clean build failed.

Two decisions come from the owner of the project:

1. The product, the target, and the module get the new name together.
2. The old name is removed. No second product and no module keeps it alive.

## Goals / Non-Goals

**Goals:**

- One name for the product, the target, the module, and the folder of the screens, stated once in `Package.swift`, as today.
- An app that imports `MockeyReduxKit` builds without a change, and a test holds that.
- Nothing that is compiled changes but names: the public API, the screens, and the engine are the same, and every test that exists passes with no change but its import.
- The history of every moved file can be followed across the move.
- After the change, the old name is found only where a document describes the past.

**Non-Goals:**

- Another name for the package, its repository, `MockeyReduxKit`, `MockeyReduxLib`, `MockeyView`, or anything inside the module.
- A time in which both names work.
- Releasing a version, and choosing its number.
- A test target for the umbrella module alone, and a test of the umbrella module that runs on a Mac.
- A check of the names in the lint workflow.

## Decisions

### One string in the manifest still names the product, the target, and the module

The constant `mockeyReduxUI = "MockeyReduxUI"` becomes `deviceMockey = "DeviceMockey"`, and the constant of the test target becomes `deviceMockey = "DeviceMockeyTests"`. The properties that use them get the same new name on `Product`, `Target`, `Target.Tests`, and `Target.Dependency`. The order of the products and of the targets stays, so the manifest reads:

```swift
products: [.mockeyReduxKit, .mockeyReduxLib, .deviceMockey],
targets: [
    .mockeyReduxKit,
    .mockeyReduxLib,
    .deviceMockey,
    .Tests.mockeyReduxLib,
    .Tests.deviceMockey
]
```

*Alternatives:* A new name for the product only is one changed line, `library(name: "DeviceMockey", targets: [.mockeyReduxUI])`. An app would then depend on `DeviceMockey` and import `MockeyReduxUI`, and the owner decided against that. New strings under the old property names would keep the old name in the manifest for no reader's benefit.

### The folders move, and the manifest states no path

`Sources/MockeyReduxUI` becomes `Sources/DeviceMockey`, and `Tests/MockeyReduxUITests` becomes `Tests/DeviceMockeyTests`, both with `git mv`. SwiftPM finds a target in the folder that has its name, so the manifest needs no `path`.

The 22 source files move as they are. Each of the 13 test files changes its import, which is one line, and `ReadmeTests.swift` changes a comment as well. Git therefore sees 35 renames and no file that was deleted and added, and `git log --follow` shows the history of a file from before the move.

The folders and the manifest change in one step, because a manifest whose target has no folder does not load. The imports follow in the same step of work, because the package does not build between the two.

*Alternatives:* A `path` in the manifest keeps the folders where they are. The folder and the module would then have two names, which every later reader has to learn, and `AGENTS.md` would have to explain it.

### The test target follows the module

The test target becomes `DeviceMockeyTests`, by the rule that gives the engine `MockeyReduxLibTests`. The commands that run the tests of the screens say `-only-testing:DeviceMockeyTests`.

*Alternatives:* The old name of the test target would save the edits of 16 lines. It would also keep the old name in the two test commands that a person copies from three documents, and in the folder beside `Sources/DeviceMockey`.

### The old name is removed in one step

The package gets no second product and no second module. An app that still names the product `MockeyReduxUI` fails when its packages are resolved, and a file that still imports the module fails to compile. Both errors name what is missing, and `CHANGELOG.md` says what to write in its place.

*Alternatives:* Keeping the old name alive takes a second product and a target `MockeyReduxUI` of its own that hands the view on, as the umbrella module does. The owner decided against it: the module has had its API for one pre-release.

### The umbrella module re-exports `DeviceMockey`, and one test file holds what an app gets from it

`Sources/MockeyReduxKit/MockeyReduxKit.swift` says `@_exported import DeviceMockey` in the place of `@_exported import MockeyReduxUI`. Its comment speaks of the engine and the user interface, and it stays.

A new file `Tests/DeviceMockeyTests/UmbrellaTests.swift` imports `MockeyReduxKit`, `SwiftUI`, and `Testing`, and no other module of the package. It holds the code of "Showing the screens" of `README.md` as an app writes it with that one import: a definition store, an engine for it, and the view of the screens in a sheet. The test target gets `MockeyReduxKit` as a third dependency for that. Like every file of the target, the file is wrapped in `#if os(iOS)`.

The probe showed that such a file proves the re-export. The tasks still check that the test fails without each of the two re-exports, with a clean build, before they count it as a check.

*Alternatives:* A test target of its own that depends on `MockeyReduxKit` only is the closest to an app. It adds a fifth target and a folder for one file, and the import of the file proves the same. A throwaway app that is built once shows that the re-export works on that day and holds nothing afterwards. No test leaves the sentence of `README.md` unheld, as it is today.

### History stays as it was written

The released sections of `CHANGELOG.md` name `MockeyReduxUI` in four lines, under 1.0.0-alpha.2 and 1.0.0-alpha.4. They describe what those releases held, so they stay, and so does every archived change of OpenSpec.

The change adds one entry under "Unreleased", in a section "Changed":

> **Breaking:** The library product and the module of the screens are named `DeviceMockey`, where they were named `MockeyReduxUI`. An app names the product `DeviceMockey` in its dependencies, and it writes `import DeviceMockey` where it wrote `import MockeyReduxUI`. An app that imports `MockeyReduxKit` needs no change. Xcode derives the scheme `DeviceMockey` in the place of `MockeyReduxUI`.

After the change, a search for `MockeyReduxUI` finds `CHANGELOG.md` and the folder `openspec/changes` only.

*Alternatives:* The new name in the released sections would make them easier to search and wrong about what was released.

### The documents say `DeviceMockey` wherever they describe the present

`README.md`, `AGENTS.md`, and `.github/copilot-instructions.md` name the module, its folder, the test target, its folder, and the two commands that run the tests of the screens. Each of those 25 lines gets the new name, and no sentence changes otherwise. The example of "Showing the screens" imports `DeviceMockey`, and `ReadmeTests.swift` stays in step with it.

Every command that the three documents name is run as it is written after the edit, as the earlier changes did.

### The specification of the products is new, and each scenario has a check

`specs/library-products/spec.md` states the products, the rule for their names, and what an app gets from the umbrella module. The specifications of the screens do not change.

| Scenario | Check |
|---|---|
| Products of the package | The output of `swift package describe --type json` |
| Module of each product | The same output: each product has one target, and the target has the name of the product |
| App that uses the engine alone | `Tests/MockeyReduxLibTests/ReadmeTests.swift`, which imports `MockeyReduxLib` in a target that depends on nothing else of the package |
| App that shows the screens | `Tests/DeviceMockeyTests/ReadmeTests.swift`, which imports `MockeyReduxLib` and `DeviceMockey` as an app does |
| App that imports the umbrella module | `Tests/DeviceMockeyTests/UmbrellaTests.swift` |

The first two are checks of the manifest and no tests, because a test cannot read the products of its own package.

### Clean builds decide

The probe showed that an incremental build can keep a result from before a module changed. Two checks therefore run as clean builds: that nothing imports the old module anymore, and that the test of the umbrella module fails without a re-export. On the Mac, a clean build is `swift build` and `swift test` with a fresh `--scratch-path`. For iOS, it is `xcodebuild` with a fresh `-derivedDataPath`.

## Risks / Trade-offs

- [An app on 1.0.0-alpha.4 that names `MockeyReduxUI` no longer builds after an update] → `CHANGELOG.md` lists the change as breaking and names the two edits. The errors of the tools name the product and the module that are missing. An app that imports `MockeyReduxKit` is not affected.
- [An app has a module with the name `DeviceMockey` already, of its own or of another package] → SwiftPM refuses two targets with one name in what an app builds. Such an app removes or renames its module, or it gives one of the two another name with the module aliases of SwiftPM.
- [`DeviceMockey` does not read as a part of `MockeyReduxKit`, as `MockeyReduxLib` does] → The owner chose the name. `README.md` lists the three products with what each one is for.
- [A build that is not clean hides an import of the old module] → The checks that decide are clean builds, see "Clean builds decide".
- [A file is put into a folder with the old name later, and no target compiles it] → `AGENTS.md` and `.github/copilot-instructions.md` name the new folders, and the last task searches for the old name and for the old folders.
- [Git shows a moved file as deleted and added] → Only the import of a test file changes with the move. The tasks check that all 35 files are staged as renames.
- [An open workspace of Xcode still shows the scheme `MockeyReduxUI`] → The schemes are derived, and `.swiftpm` is ignored by Git. Xcode derives them again when it opens the package, and the tasks check `xcodebuild -list`.
- [The test of the umbrella module runs on iOS only] → A Mac compiles the test target without declarations, as it does for every test of the screens. The tests of the engine run on the Mac with `import MockeyReduxLib`.
- [The name of a module is a part of the names that the tools show, such as in a crash log] → A crash log of an app says `DeviceMockey` from the next release on. No source of the package reads such a name.

## Migration Plan

An app that uses the screens without the umbrella module makes two edits, and no other:

1. In its manifest, or in the list of package products in Xcode, it names the product `DeviceMockey` where it named `MockeyReduxUI`.
2. In its sources, it writes `import DeviceMockey` where it wrote `import MockeyReduxUI`.

No type has another name, no call changes, and no stored file is read differently. An app that imports `MockeyReduxKit`, and an app that uses `MockeyReduxLib` alone, change nothing.

Going back means reverting the change. It writes nothing that outlives it: no stored file, no setting, and no tag.
