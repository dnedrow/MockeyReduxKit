# Tasks

## 1. Package and fixtures

- [x] 1.1 Add a `LICENSE` file for GPL-2.0-or-later in the form of the `LICENSE` of `mockey-kt`, and verify that it holds the line `SPDX-License-Identifier: GPL-2.0-or-later`
- [x] 1.2 Declare `platforms: [.iOS(.v15)]` in `Package.swift`, state the platform in the project shape of `.github/copilot-instructions.md`, and verify that `swift build` succeeds on the Mac
- [x] 1.3 Copy the fixture documents from the tests of `mockey-kt` into `Tests/MockeyReduxKitTests/Fixtures`: `full.json` (the document of `ModelSerializationTest.definitionsAreWrittenInThisForm` with `"formatVersion": 1` added), `small.json` (`smallDocument` of `EngineImportExportTest`), and `empty.json` (`{"formatVersion": 1}`). Add a `README.md` beside them that names the commit of `mockey-kt`. Verify that `python3 -m json.tool` accepts each file
- [x] 1.4 Add `Fixtures` to the resources of the test target in `Package.swift`, and verify with a test that it finds and reads `empty.json` from the test bundle

## 2. Definitions model

- [x] 2.1 Add the identifier types for services, scenarios, plans, and twist configurations, which refuse a blank text, and verify with tests that a blank identifier cannot be created and that two identifiers with the same text are equal
- [x] 2.2 Add the tags type, which can only be created normalized, and verify with tests that `Regression  smoke` and `REGRESSION` give the tags `regression` and `smoke`, in that order
- [x] 2.3 Add the model as immutable `Sendable` and `Hashable` values with documentation comments: definitions, service, scenario, header, match criterion, response mode, plan, plan item, twist configuration, twist pair, settings, outbound proxy, and scenario reference. Verify with tests that a service, a scenario, and a plan item that are created with only their required attributes have the default values that the spec `definitions-document` lists
- [x] 2.4 Remove `hello()` and the `example` test, name a test that exists in the single-test command of `.github/copilot-instructions.md`, and verify that `swift test` passes and that the command of the instructions runs as written

## 3. Reading a definitions document

- [x] 3.1 Add the fault of a refused document with its cases (not JSON, not a JSON object, format version, missing member, unknown member, value that a member cannot have, half of a surrogate pair) and the path of the member, and verify with tests that the description of each case names the problem and the member
- [x] 3.2 Add the coding helper that gives an omitted member its default and refuses an unknown member, and `init(from:)` for every type of the model. Verify with tests for every scenario of "Omitted members have their default values", "Required members", "Unknown members are refused", "Response modes", and "Match criteria"
- [x] 3.3 Add the reader, which checks the format version before it decodes anything else and accepts a byte order mark, and verify with tests for every scenario of "Format version", "A refused document is explained", and "Document with a byte order mark"
- [x] 3.4 Verify with tests that `full.json`, `small.json`, and `empty.json` are read into the definitions that their tests in `mockey-kt` build in code, and that every scenario of "Order is kept", "Rule sets and schemas are kept as text", "Tag normalization", and "References are kept as the document states them" passes
- [x] 3.5 Find out with a test what Foundation does with the escape `\ud83d` that has no second half. Make the reader refuse it with the fault for half of a surrogate pair, by looking for the escape before decoding if Foundation does not refuse it, and verify with tests for both scenarios of "Half of a surrogate pair is refused"

## 4. Writing a definitions document

- [x] 4.1 Add `encode(to:)` for every type of the model, which leaves out a member at its default, and the writer, which states `formatVersion` 1, sorts the members, and pretty-prints. Verify with tests for "Definitions without content" and "Written twice"
- [x] 4.2 Verify with a test that definitions with every attribute at a value other than its default are equal after they were written and read ("Written and read back")
- [x] 4.3 Verify with a test that the definitions of `full.json` and of `small.json`, written, are the same JSON value as the fixture ("Same members as Mockey Redux writes")

## 5. Storage

- [x] 5.1 Add the storage port with the synchronous operations `load` and `save`, the failure of a storage, and the storage in memory. Verify with tests that a new storage in memory gives empty definitions and gives back what was saved last
- [x] 5.2 Add the file storage. Verify with tests in a temporary directory for "No file yet", "File that is no definitions document", "File of a newer format", "The directory of the file does not exist yet", and "Reading the file as a document"
- [x] 5.3 Verify with a test that a save replaces the file and does not write into it: a handle that was opened on the file before the save still reads the complete old document, a new read gives the new document, and no temporary file is left in the directory

## 6. Definition store

- [x] 6.1 Add the definition store as an actor that starts with the definitions of its storage, uses the storage in memory when none is named, gives the current definitions, and imports a document by reading it, saving the definitions, and then making them current. Verify with tests for every scenario of "Import replaces the current definitions", "Storage in memory", "Replaceable storage", and "A value that was read stays as it is"
- [x] 6.2 Verify with tests that a refused document and a storage that fails to save leave the current definitions and the file as they were ("A refused document changes nothing", "Failed save is not applied"), and that a store on a file gives the same definitions after it is created again ("Acknowledged import is in the file", "Start after an import", "Same document imported twice")
- [x] 6.3 Verify with tests that run tasks at the same time that two imports leave the store and the storage with the definitions of one document, and that every read during an import gives complete definitions ("Two imports at the same time", "Reading during a replacement")
- [x] 6.4 Describe the package in `README.md`: what it does, how to create a store and import a document, the two storages, that the app chooses the location of the file and with it the protection and the backup, the license, and that the package is meant for debug and test builds. Verify that the code of the README compiles, by keeping the same code in a test

## 7. Integration checks

- [x] 7.1 Run `swift build` and `swift test`, and verify that both succeed
- [x] 7.2 Run `swiftlint lint --strict Sources/MockeyReduxKit Tests/MockeyReduxKitTests Package.swift`, and verify that it reports no violation and that `.swiftlint.baseline` is unchanged
- [x] 7.3 Build the package for iOS with `xcodebuild build -scheme "Mockey Redux Kit" -destination "generic/platform=iOS Simulator" -skipPackagePluginValidation`, and verify that the build succeeds and that `git status` shows no new untracked file (ignore `.swiftpm/` in `.gitignore` if the build creates it)
- [x] 7.4 Go through the scenarios of both specs and verify that each one has a test, with "App ended during a save" covered by the test of task 5.3
