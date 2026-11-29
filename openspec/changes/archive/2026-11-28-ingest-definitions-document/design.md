# Design

## Context

See `proposal.md` for the motivation. The package is a bare SwiftPM library: one target with a placeholder function, one Swift Testing target, SwiftLint as a build-tool plugin, and Swift tools 6.4 with `ApproachableConcurrency`. It declares no platforms.

The definitions document comes from `mockey-kt` (Mockey Redux, at commit `dd3fabc` when this was written). These facts about it shape the design:

- The engine of `mockey-kt` works on an immutable `Definitions` value, and it keeps that value through a `DefinitionStorage` port with two operations, `load` and `save`. It has a storage in memory and one in files. No database is involved.
- The writer leaves out every member that has its default value. A server without definitions exports `{"formatVersion": 1}`, and a service can be as short as `id`, `name`, and `mockUrl`.
- The reader is strict. It refuses an unknown member, a missing required member, and a format version above 1. A document without `formatVersion` counts as version 1.
- Rule sets and response schemas are JSON texts inside JSON strings. `mockey-kt` keeps them as they were entered, and an import validates none of them.
- Order carries meaning: routing prefers the service that was created first, and the earliest scenario becomes the default when a default is missing.

The goal is an embedded mock engine. A later change will read the current definitions while it answers a request, on whatever thread the URL loading system uses.

Three constraints come from the owner of the project: the package is for iOS and not for macOS, the license is GPL-2.0-or-later, and SwiftData is optional.

## Goals / Non-Goals

**Goals:**

- One model of definitions, which has the shape of the document, so that no mapping between a wire form and a stored form exists.
- A reader that agrees with the reader of `mockey-kt` about every document that `mockey-kt` exports, and that refuses loudly what it does not understand.
- Definitions that a later engine can read from any thread.
- `swift build` and `swift test` keep working on a Mac, with no simulator.

**Non-Goals:**

- Answering requests: routing, scenario responses, rule sets, inspectors, delays, twisting, and forwarding to real services.
- Applying plans. The default plan of a document is read and kept, and nothing applies it yet, although `mockey-kt` applies it after a load.
- The import of `mockey-kt` that merges a document into existing definitions and reports additions and conflicts.
- Checks across definitions, such as two services with one mock URL pattern. `mockey-kt` reports those as diagnostics and blocks nothing.
- Export documents of Mockey 2.x, which are XML, and the directory layout of the file storage of `mockey-kt`.
- Fetching a document from a server, changing single definitions, observing changes, request history, and any UI.
- A document that is byte-identical to the text that `mockey-kt` writes. Only the JSON value is the same.

## Decisions

The parts and how they depend on each other:

```
document (bytes)
      |
      v
+------------------+
| reader           | --> fault that names the problem
+------------------+
      |  Definitions (immutable value)
      v
+------------------+  load / save  +------------------+
| definition store | ------------> | storage port     |
| (actor)          |               +------------------+
+------------------+                  |            |
      |                               v            v
      v                         file storage   storage in memory
current definitions             (writer,       (the default)
(read by callers)                atomic)
```

### The model mirrors `mockey-kt` and is made of immutable values

`Definitions` holds services, plans, twist configurations, and settings, and a service holds its scenarios. All of them are structs and enums that are `Sendable`, `Hashable`, and `Codable`, and each kind of definition has an identifier type of its own. Tags are a type that can only be created normalized. Type names follow `mockey-kt`, spelled by the Swift API Design Guidelines, and the members of the document keep their names.

A value that never changes is safe to hand to the engine on any thread, and the later ports of routing, rule sets, and plans can follow the Kotlin code function by function.

*Alternative:* classes that are observed and changed in place. They would need isolation for every read, and they would move away from the reference implementation.

### The stored form is the definitions document, and there is no database

The file storage holds one definitions document. Loading reads it with the same reader as an import, and saving writes it with the writer.

*Alternative:* SwiftData. It would add a second model of `@Model` classes, a mapping in both directions, position columns (relationships do not keep order), a migration plan beside `formatVersion`, and a snapshot that has to be rebuilt for the engine after every change, because model objects cannot leave their actor. It would also raise the floor to iOS 17 and break `swift test` on the Mac, where the host builds at macOS 12 and SwiftData needs 14. SwiftData pays off for lists that `@Query` drives and for data that does not fit in memory, and neither applies here. The storage port keeps the way open. Request history, which is no part of a document, is the first data that would suit a database.

### Reading and writing use `Codable` with hand-written coding

Every type of the model has its own `init(from:)` and `encode(to:)`, built on one small helper. The helper knows the members of a type, gives an omitted member its default, refuses a member that it does not know, and leaves out a member that is at its default when it writes. The match criterion is coded by its `type` member. The format version is checked before anything else is decoded.

*Alternatives:* Synthesized `Codable` ignores unknown members and writes defaults, so it does neither half. A reader that walks a JSON tree by hand does the same work with more code, and without the coding paths that name a member in a fault.

### The writer is deterministic

The writer sorts the members of every object and pretty-prints, so that equal definitions always give the same bytes. That makes "unchanged definitions leave the file unchanged" true without a comparison. Member order and whitespace differ from the text of `mockey-kt`, which its reader does not mind.

### A fault names the problem in the words of this package

A refused document gives a typed fault: not JSON, not an object, format version (found and read), missing member, unknown member, or a value that a member cannot have. Each fault carries the path of the member where there is one. The messages of `mockey-kt` come from its serialization library and are not copied.

### The reader looks at one definition at a time

References are kept as the document states them, including the ones that name nothing, and no rule across definitions is checked. That is what `mockey-kt` does when it loads. The integrity of designations belongs to the changes that add the engine and the diagnostics. Two definitions with one identifier are not looked for: an export of `mockey-kt` never has them.

### Half of a surrogate pair is refused

`mockey-kt` can write an escape for half of a surrogate pair, because a JVM string can hold one. A Swift `String` cannot. The choices are to refuse the document or to change the text, and a strict reader does not change a text silently. Foundation refuses such an escape too, but as a text that is not JSON. The reader therefore looks for the escape before it decodes, so that the fault says what is really wrong.

### One actor holds the current definitions, and the storage port is synchronous

A definition store, which is an actor, holds the current value. An import reads the document, saves the definitions, and only then makes them current. The storage port has the two operations of the port of `mockey-kt`, `load` and `save`. Here both are synchronous. With no suspension point between the save and the switch, an import is one uninterrupted step in the actor, so imports cannot interleave, and the storage never holds other definitions than the store. The file is small, and a save takes little time.

*Alternative:* an asynchronous port. It would allow a storage that works over a network, which nothing needs, and it would make the actor reentrant in the middle of an import.

How an engine that must not wait gets the latest value is left to the change that adds the engine. It can keep the value that it was given, or the store can publish each new value to a lock.

### The file storage writes one file atomically, at a URL that the caller names

A save creates the directory when it is missing, and it replaces the file in one step, through a temporary file beside it. A load of a file that does not exist gives empty definitions and creates nothing. The package chooses no location: the app knows where its data belongs, which protection it needs, and whether it is backed up.

*Alternative:* the layout of `mockey-kt`, with a file for every service, scenario, and response body. That layout serves hand edits and version control on a server, and neither happens on a device.

### The storage in memory is the default

A store that is created without a storage keeps its definitions in memory, as an engine of `mockey-kt` does. UI tests want definitions that are gone with the process. The file storage is for a choice that has to survive a relaunch.

### An import replaces

The document becomes the definitions, as with `--initial-definitions` of the server. Identifiers are kept, because nothing is left that could have them already.

*Alternative:* the merging import of the admin API. It is several hundred lines of rules with a report, and an app that is fed a document needs none of it. It can come as a change of its own.

### One target, iOS as the only declared platform, the Mac as build host

The package keeps its single library target, with folders for the model, the document, and the storage. `Package.swift` declares `platforms: [.iOS(.v15)]`. That is the floor that this toolchain uses for a package that declares none, so the entry states the intent and changes no build. Nothing in this change needs a newer API.

SwiftPM always builds for the machine that it runs on, so `swift build` and `swift test` compile the package for macOS, at the default floor of macOS 12. The package gets no macOS entry and no code for macOS. The Mac only runs the tests, which need nothing from iOS.

### Fixture documents come from the tests of `mockey-kt`

The tests read documents that are copied from `mockey-kt`: the full document of `ModelSerializationTest`, with `formatVersion` added, the small document of `EngineImportExportTest`, and the export of a server without definitions. A note beside the fixtures records the commit that they come from. The same license in both repositories allows the copy.

## Risks / Trade-offs

- [The format of `mockey-kt` changes] → The reader refuses what it does not know, so a change shows up as a fault and not as a wrong answer. The fixtures and their recorded commit show what was tested against.
- [The two readers disagree on corners that no export has] → They probably differ on a number that is written as a text, on an explicit `null` for a member that has a default, and on the splitting and sorting of tags with characters outside ASCII. None of this was tested against `mockey-kt`, and none of it is pinned. A corner gets a requirement when it turns up in practice.
- [All definitions are in memory, and every save writes the whole file] → That suits sets of the size that Mockey manages. If a set grows to many megabytes, response bodies can move to files of their own, as in `mockey-kt`, or a database can sit behind the storage port.
- [Recorded responses can hold tokens and personal data] → The app chooses the location of the file, and with it the protection and the backup. `README.md` says so.
- [`Service`, `Settings`, `Plan`, and `Header` are names that an app may use itself] → A consumer qualifies them with the module name. No type gets the name of the module, which would make that impossible.
- [A later change needs an API that macOS 12 does not have] → The Mac build then needs an availability annotation or a macOS entry in `platforms`. That is decided when the first such API is needed.
- [GPL-2.0-or-later covers an app that links the package and is distributed] → The package is meant for debug and test builds. `README.md` says so.
- [Services would answer as the document states, not as its default plan would set them] → Nothing answers yet. The change that adds plans applies the default plan at startup and after an import.

## Open Questions

- Is iOS 15 the right floor, or do the apps that will use the package allow a higher one?
- Should the package offer a default location for the file, and exclude it from backups?
- Should the lint workflow get a job that runs `swift test`?
- Should `mockey-kt` publish its fixture documents, so that both repositories test the same files?
