# Agent Instructions

## Project Overview

MockeyReduxKit is a Swift package for iOS. It is meant to become an embedded mock engine: it answers an app's own HTTP requests on the device, from the definitions that Mockey Redux manages.

- The package has one library target, `MockeyReduxKit`, under `Sources/MockeyReduxKit`, and one test target, `MockeyReduxKitTests`, under `Tests/MockeyReduxKitTests`. There is no Xcode project.
- The library is for iOS only. It is not used on macOS: a Mac only builds the package and runs its tests.
- The definitions and their document format come from Mockey Redux (`mockey-kt`, <https://github.com/dnedrow/MockeyRedux>), which is the reference for what they mean.
- The project is licensed under GPL-2.0-or-later.

## Development Conventions

- The package uses Swift tools version 6.4. Keep the `ApproachableConcurrency` upcoming feature on every target.
- Put library code and public API in `Sources/MockeyReduxKit`, and tests in `Tests/MockeyReduxKitTests`.
- Use Swift Testing (`import Testing`, `@Test`, and `#expect`) for tests, not XCTest.
- Do not add features or code paths for macOS.
- Change dependencies and plugins in `Package.swift`, and commit the update of `Package.resolved` with them.
- Treat strict SwiftLint as a required check. SwiftLint runs as a build-tool plugin on the library target, and `.swiftlint.baseline` is empty: fix a violation instead of adding it to the baseline.
- Use the names of `mockey-kt` for what it defines: definitions, service, scenario, plan, twist configuration, and rule set. "Rules" are rule sets, never the definitions as a whole.
- Write code, comments, documentation, and commit messages in American English.
- All documentation, including [DocC](https://www.swift.org/documentation/docc/), Markdown files, etc., should be written with a conversational tone, proper grammar, and correct spelling. Avoid using the first person in documentation. Documentation should be targeted at mid-level developers.
- 
## Validation

Run the smallest applicable check for a change, from the repository root:

```shell
swift build
swift test
swift test --filter <name of a test or a suite>
swiftlint lint --strict Sources/MockeyReduxKit Tests/MockeyReduxKitTests Package.swift
```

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
docs: describe the storages in the README
build: declare iOS as the platform of the package
chore(openspec): archive the ingest-definitions-document change
feat(storage)!: make the storage port asynchronous
```
