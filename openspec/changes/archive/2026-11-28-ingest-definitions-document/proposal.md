# Proposal

## Why

MockeyReduxKit is meant to become an embedded mock engine for iOS apps: it will answer an app's own HTTP requests on the device, from the definitions that Mockey Redux (`mockey-kt`) manages. Before it can answer anything, it has to take in the definitions document that a Mockey Redux server exports, and keep it. The package holds only a placeholder today, so this is the first step.

## What Changes

- Add an immutable model of definitions that mirrors the model of `mockey-kt`: services with their scenarios, plans, twist configurations, and settings.
- Read a definitions document of format version 1 into that model, as strictly as the `mockey-kt` reader does: omitted members get their defaults, and a document with an unknown member or a newer format version is refused with a fault that names the problem.
- Write definitions back as a definitions document. That is the form in which they are stored.
- Add a definition store that holds the current definitions and replaces them as a whole with those of an imported document.
- Add a storage port with two implementations: a file that holds one definitions document and is written atomically, and an in-memory storage for tests.
- Declare iOS as the platform of the package, and remove the placeholder `hello()` function and its test.
- License the repository under GPL-2.0-or-later, the license of `mockey-kt`, so that fixtures and ported behavior can move between the two repositories.

Nothing answers a request yet. Routing, scenario responses, rule sets, plans, and the interception of an app's requests come with later changes, and so does an import that merges into existing definitions. `design.md` lists the non-goals.

## Capabilities

### New Capabilities

- `definitions-document`: The definitions document as the Kit reads and writes it: its members and their defaults, the format version, what makes a document unreadable, and the form in which definitions are written.
- `definition-storage`: How the Kit holds and keeps definitions: the current definitions, replacing them with those of an imported document, when a change is saved, the guarantees for the stored file, and loading at startup.

### Modified Capabilities

None. The project has no specs yet.

## Impact

- **Public API**: new types for the definitions model, the document reader and writer, the definition store, and the storage port. `hello()` is removed, which no consumer uses.
- **`Package.swift`**: gains a `platforms` entry for iOS, and the test target gains resources for the fixture documents. No new dependency.
- **Tests**: fixture documents that are copied from the tests of `mockey-kt` become the contract between the two repositories.
- **Documentation**: `README.md` and `.github/copilot-instructions.md` describe the package as it is after this change.
- **Repository**: a `LICENSE` file is added.
- **`mockey-kt`**: is not changed. Its definitions document, format version 1, becomes a format that this package depends on.
