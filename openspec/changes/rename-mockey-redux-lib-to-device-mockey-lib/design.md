# Design

## Context

See `proposal.md` for the motivation. The change does for the engine what the change `rename-mockey-redux-ui-to-device-mockey` did for the screens, and it follows the decisions of that change where they apply.

The package has three library products, and each is made of one target with the same name, as the specification `library-products` requires. `Package.swift` states the name of the engine once: the string constant `"MockeyReduxLib"` names the product, the target, and the dependency of four other targets, and `"MockeyReduxLibTests"` names the test target.

These places name the module today, outside the released sections of `CHANGELOG.md` and the archive of OpenSpec:

| Where | What |
|---|---|
| `Package.swift` | The two string constants, and the properties `mockeyReduxLib` of `Product`, `Target`, `Target.Tests`, `Target.Dependency`, `String`, and `String.Tests` |
| `Sources/MockeyReduxKit/MockeyReduxKit.swift` | `@_exported import MockeyReduxLib` |
| `Sources/MockeyReduxLib` | The folder of 55 files. No file in it names the module. |
| `Tests/MockeyReduxLibTests` | The folder of 78 Swift files, and its folder `Fixtures` with 4 files. 40 of the Swift files have `@testable import MockeyReduxLib`, and 36 have `import MockeyReduxLib`. `Support.swift` also names the test target, in the name of a temporary directory. |
| `Sources/DeviceMockey` | 16 of the 22 files have `import MockeyReduxLib`. |
| `Tests/DeviceMockeyTests` | 11 of the 14 files have `import MockeyReduxLib`, and a comment of `UmbrellaTests.swift` names the module. |
| `README.md` | 5 lines |
| `AGENTS.md` | 2 lines |
| `.github/copilot-instructions.md` | 3 lines |
| `openspec/specs/library-products/spec.md` | 7 lines, in all three requirements |

These facts shape the design:

- The engine makes no text of the name of its module. No string of its sources holds the name, the engine declares no class, whose description would name the module, and its errors are structures and enumerations. File storage writes the definitions document and the record of picks, and neither names a module or a type. A new name of the module therefore changes nothing that runs and nothing that is stored.
- The tests of the engine find their fixture documents through `Bundle.module`, which SwiftPM generates for the test target. No source names the bundle.
- Every file with more than one import has its imports in alphabetical order. No lint rule requires that, because `sorted_imports` is not enabled, but `swiftlint lint --only-rule sorted_imports Sources Tests` reports no violation. `DeviceMockeyLib` comes before `Foundation`, where `MockeyReduxLib` comes after it.
- Every file of the screens and of their tests is wrapped in `#if os(iOS)`, with its imports. A Mac therefore compiles the engine, the tests of the engine, and the umbrella module, and it compiles no import of the screens.
- No command of `README.md`, `AGENTS.md`, or `.github/copilot-instructions.md` names the module of the engine or its test target.
- `Tests/DeviceMockeyTests/UmbrellaTests.swift` imports `MockeyReduxKit` and no other module of the package. The last change showed with clean builds that the file does not compile when the umbrella module loses a re-export.
- The last change also found that an incremental build can report success after a module changed, where a clean build fails.
- Xcode derives the schemes `DeviceMockey`, `MockeyReduxKit`, `MockeyReduxKit-Package`, and `MockeyReduxLib` from the package.

The steps of the change were rehearsed in a throwaway copy of the repository, which was removed afterwards. The counts of this document and of `tasks.md` are measured there: the 137 renames, the files in which an import moves, and the lines that change in each file. With no change but the names, the 781 tests of the engine passed on the Mac, and the 180 tests of the screens passed on an iOS Simulator from a clean folder.

The owner asked for the same thing that was done for the screens. Two decisions of that change therefore hold here:

1. The product, the target, and the module get the new name together.
2. The old name is removed. No second product and no module keeps it alive.

## Goals / Non-Goals

**Goals:**

- One name for the product, the target, the module, and the folder of the engine, stated once in `Package.swift`, as today.
- An app that imports `MockeyReduxKit` builds without a change, which the test of the umbrella module holds.
- Nothing that is compiled changes but names: the public API and the behavior of the engine are the same, and every test passes with no change but its import.
- The history of every moved file can be followed across the move.
- Every file keeps its imports in alphabetical order.
- After the change, the old name is found only where a document describes the past.

**Non-Goals:**

- Another name for the package, its repository, `MockeyReduxKit`, `DeviceMockey`, or anything inside the module, such as `MockeyEngine`.
- A time in which both names work.
- Releasing a version, and choosing its number.
- Running the tests of the engine on an iOS Simulator. They run on the Mac, as before.
- A lint rule for the order of the imports.

## Decisions

### One string in the manifest still names the product, the target, and the module

The constant `mockeyReduxLib = "MockeyReduxLib"` becomes `deviceMockeyLib = "DeviceMockeyLib"`, and the constant of the test target becomes `deviceMockeyLib = "DeviceMockeyLibTests"`. The properties that use them get the same new name on `Product`, `Target`, `Target.Tests`, and `Target.Dependency`. The order of the products and of the targets stays, so the manifest reads:

```swift
products: [.mockeyReduxKit, .deviceMockeyLib, .deviceMockey],
targets: [
    .mockeyReduxKit,
    .deviceMockeyLib,
    .deviceMockey,
    .Tests.deviceMockeyLib,
    .Tests.deviceMockey
]
```

*Alternatives:* A new name for the product only is one changed line. An app would then depend on `DeviceMockeyLib` and import `MockeyReduxLib`, which the specification `library-products` forbids and the owner decided against for the screens.

### The folders move, and the manifest states no path

`Sources/MockeyReduxLib` becomes `Sources/DeviceMockeyLib`, and `Tests/MockeyReduxLibTests` becomes `Tests/DeviceMockeyLibTests`, both with `git mv`. SwiftPM finds a target in the folder that has its name, so the manifest needs no `path`. The folder `Fixtures` moves with the tests, and `resources: [.copy("Fixtures")]` stays as it is, because the path is relative to the folder of the target.

The 55 source files and the 4 fixture files move as they are. Of the 78 test files, 76 change their import, which is one line, and 2 import no module of the package. Git therefore sees 137 renames and no file that was deleted and added, and `git log --follow` shows the history of a file from before the move.

The folders and the manifest change in one step, because a manifest whose target has no folder does not load.

*Alternatives:* A `path` in the manifest keeps the folders where they are. The folder and the module would then have two names, and the folder of the screens already follows its module.

### The test target follows the module

The test target becomes `DeviceMockeyLibTests`, by the rule that gives the screens `DeviceMockeyTests`. `Support.swift` names its temporary directories after the test target, so that name follows as well. It is the one line of the tests that changes beside an import.

*Alternatives:* The old name of the test target would save the move of 82 files. It would also keep the old name in the folder beside `Sources/DeviceMockeyLib`, and in the two documents that say where the tests of the engine belong.

### The old name is removed in one step

The package gets no second product and no second module. An app that still names the product `MockeyReduxLib` fails when its packages are resolved, and a file that still imports the module fails to compile. Both errors name what is missing, and `CHANGELOG.md` says what to write in its place.

*Alternatives:* Keeping the old name alive takes a second product and a target `MockeyReduxLib` of its own that re-exports the engine, as the umbrella module does. The owner decided against that for the screens and asked for the same here.

### Every import goes to its place in the alphabet

A file that imports the module imports `DeviceMockeyLib`, and the line stands where the alphabet has it among the imports of the file. That is another line than before wherever a file imports `Foundation`:

| Where | Files in which the line moves |
|---|---|
| `Tests/DeviceMockeyLibTests` | 50 of the 76, in which it moves above `import Foundation` |
| `Sources/DeviceMockey` | `Texts/Texts.swift`, of the 16 |
| `Tests/DeviceMockeyTests` | `Support.swift`, of the 11 |
| `README.md` | The first example, under "Importing a definitions document" |

In every other file, and in the umbrella module, the line stays where it is. An example of `README.md` has its imports in the order of the test file that holds it, as the last change left them.

*Alternatives:* The new name on the old line is the smallest edit, and it would leave 52 files as the only ones whose imports are out of order. Enabling `sorted_imports` would hold the order from now on, and it is a change to the lint rules of the project, which this change does not make.

### The Mac checks the engine, and an iOS Simulator checks the screens

The imports change in two steps, and each step has its own check:

1. The umbrella module and the tests of the engine import `DeviceMockeyLib`. `swift build` and `swift test` on the Mac compile the engine under its new name and run its 781 tests.
2. The sources and the tests of the screens import `DeviceMockeyLib`. A Mac does not compile those imports, so `xcodebuild` builds the package for iOS and runs the 180 tests of the screens on both simulators.

Between the two steps, the package builds on the Mac and not for iOS.

*Alternatives:* One step for all imports is checked by the same commands. A failure would then not say which half caused it.

### The umbrella module re-exports `DeviceMockeyLib`, and its test stays as it is

`Sources/MockeyReduxKit/MockeyReduxKit.swift` says `@_exported import DeviceMockeyLib` in the place of `@_exported import MockeyReduxLib`. The line stays the second of the two, after `@_exported import DeviceMockey`.

`UmbrellaTests.swift` keeps its one import and its code. Its comment names the two modules that the umbrella module re-exports, so it says `DeviceMockeyLib`. The file compiles for as long as the umbrella module gives it the definition store and the engine, whatever the module that declares them is named. The check that the file fails without a re-export does not depend on a name, so it is not repeated: a clean build of the tests for iOS shows that the re-export is there.

### History stays as it was written

The released sections of `CHANGELOG.md` name `MockeyReduxLib` in five lines, under 1.0.0-alpha.2, 1.0.0-alpha.4, and 1.0.0-alpha.5. They describe what those releases held, so they stay, and so does every archived change of OpenSpec.

The change adds one entry under "Unreleased", in a section "Changed":

> **Breaking:** The library product and the module of the engine are named `DeviceMockeyLib`, where they were named `MockeyReduxLib`. An app names the product `DeviceMockeyLib` in its dependencies, and it writes `import DeviceMockeyLib` where it wrote `import MockeyReduxLib`. An app that imports `MockeyReduxKit` needs no change. Xcode derives the scheme `DeviceMockeyLib` in the place of `MockeyReduxLib`.

After the change, a search for `MockeyReduxLib` finds `CHANGELOG.md`, the folder `openspec/changes`, and the main specification `library-products`. The main specification follows when the change is archived, which is when OpenSpec brings a main specification up to date.

### The documents say `DeviceMockeyLib` wherever they describe the present

`README.md` names the module in the list of the products, in the sentence about the imports of its examples, and in the imports of two examples. `AGENTS.md` and `.github/copilot-instructions.md` name the module, its folder, the test target, and the folder of the test target. Each of those 10 lines gets the new name, and no sentence changes otherwise. No command changes.

### The specification changes in place, and each scenario keeps its check

`specs/library-products/spec.md` states the three requirements again with the new name. No requirement is added or removed, and the scenarios keep their names.

| Scenario | Check |
|---|---|
| Products of the package | The output of `swift package describe --type json` |
| Module of each product | The same output: each product has one target, and the target has the name of the product |
| App that uses the engine alone | `Tests/DeviceMockeyLibTests/ReadmeTests.swift`, which imports `DeviceMockeyLib` in a target that depends on nothing else of the package |
| App that shows the screens | `Tests/DeviceMockeyTests/ReadmeTests.swift`, which imports `DeviceMockey` and `DeviceMockeyLib` as an app does |
| App that imports the umbrella module | `Tests/DeviceMockeyTests/UmbrellaTests.swift` |

### Clean builds decide

An incremental build can keep the module `MockeyReduxLib` from before the change, and a file that still imports it would then compile. Two checks therefore do not rely on an incremental build: a search shows that nothing imports the old module anymore, and the last builds and test runs start from clean folders. On the Mac, that is `swift build` and `swift test` with a fresh `--scratch-path`. For iOS, it is `xcodebuild` with a fresh `-derivedDataPath`.

## Risks / Trade-offs

- [Every app that does not import the umbrella module stops building after an update, because the examples of `README.md` import `MockeyReduxLib`] → `CHANGELOG.md` lists the change as breaking and names the two edits. The errors of the tools name the product and the module that are missing. No call and no type changes.
- [An app has a module with the name `DeviceMockeyLib` already] → SwiftPM refuses two targets with one name in what an app builds. Such an app renames its module, or it gives one of the two another name with the module aliases of SwiftPM.
- [`DeviceMockey` and `DeviceMockeyLib` differ by three letters, so one is easily written for the other] → A file that imports the wrong one does not compile, because the engine has no view and the screens have no definition store. `README.md` lists the products with what each one is for.
- [`MockeyReduxKit` is then the only product whose name begins with `MockeyRedux`] → The owner asked for the name of the engine. See "Open Questions".
- [A build that is not clean hides an import of the old module] → See "Clean builds decide".
- [A text of the engine holds the name of the module after all] → The tests of the engine compare the texts of explanations and of reasons word for word, in `HandlingExplanationTests.swift` and `RuleSetReadingTests.swift` among others, and every test has to pass with no change but its import.
- [The bundle of the fixture documents gets another name with its test target] → `Bundle.module` finds the bundle, and `FixtureTests.swift` fails when a fixture is missing.
- [Git shows a moved file as deleted and added] → A moved file changes in one line at most, and `Support.swift` in two. The smallest moved file that changes has 29 lines. The tasks check that all 137 files are staged as renames.
- [A file is put into a folder with the old name later, and no target compiles it] → `AGENTS.md` and `.github/copilot-instructions.md` name the new folders, and the tasks search for the old name and for the old folders.
- [The main specification names the old module until the change is archived] → The delta specification of the change states the new text, and the search of the tasks expects the main specification among its results.
- [An open workspace of Xcode still shows the scheme `MockeyReduxLib`] → The schemes are derived, and `.swiftpm` is ignored by Git. Xcode derives them again when it opens the package, and the tasks check `xcodebuild -list`.
- [The name of a module is a part of the names that the tools show, such as in a crash log] → A crash log of an app says `DeviceMockeyLib` from the next release on. No source of the package reads such a name.

## Migration Plan

An app that does not import the umbrella module makes two edits, and no other:

1. In its manifest, or in the list of package products in Xcode, it names the product `DeviceMockeyLib` where it named `MockeyReduxLib`.
2. In its sources, it writes `import DeviceMockeyLib` where it wrote `import MockeyReduxLib`.

No type has another name, no call changes, and file storage reads the files that it wrote before. An app that imports `MockeyReduxKit` changes nothing.

Going back means reverting the change. It writes nothing that outlives it: no stored file, no setting, and no tag.

## Open Questions

- Whether the umbrella module and the package keep the name `MockeyReduxKit`. The owner asked for the engine only, so both keep their names here. Another name would be a change of its own, and nothing of this change depends on the answer.
