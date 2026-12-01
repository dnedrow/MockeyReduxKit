# Design

## Context

See `proposal.md` for the motivation. A `DefinitionStore`, which is an actor, holds the current definitions as one value and counts every change in a revision. Its storage keeps the definitions as they were imported. A start and an import are loads, and a load applies the default plan. A caller applies another plan with `applyPlan(_:)` or `applyPlan(named:)`, which changes the current definitions only and declares `throws(PlanNotFound)`. Nothing changes a single service, and nothing but the imported document lasts from one launch to the next. A `MockeyEngine` compiles the definitions once for each revision.

These facts about `mockey-kt` (Mockey Redux) at commit `dd3fabc` shape the design:

- What a pick does to a service exists there as an update of a service: `ServiceChanges.update` with another default scenario, response mode, or delay. Only a scenario of the service can become its default scenario, and an update changes only what it sets.
- It has nothing like the record. A server remembers a change by saving its definitions, in writable mode only, and a start applies the default plan over what was saved.
- `reset()` removes every definition, and `reload()` loads the stored definitions again.
- Its file storage requires the identifier of a scenario to be distinct only among the scenarios of one service.

Eight decisions come from the owner of the project:

1. A pick is the default scenario, the response mode, or the delay of one service, or a plan that sets those for several services at once. The enabled twist configuration cannot be picked.
2. An import drops the picks.
3. `applyPlan` stays as it is, in memory only. A pick is a separate operation, and it is remembered.
4. This change is for the engine only. Screens come in a later change.
5. Picks and the plans that a caller applies are kept strictly apart: a pick remembers only what was picked, and taking the picks back takes back only the picks.
6. `DefinitionStorage` gets two more requirements for the record. That breaks a storage that an app supplies.
7. A record that cannot be read never keeps a store from starting. The store starts without picks.
8. An import never lets picks count again that were left behind for its document. It removes such a record before it saves the document, and it fails when it cannot. A record that cannot be read keeps no document from being imported, as it keeps no store from starting.

The proposal left five points to this design. Where each one is decided:

| Open point of the proposal | Decided by |
|---|---|
| What a pick remembers of its service | Decision 5 of the owner: the picked setting only. See "A pick remembers the picked setting only". |
| What taking the picks back does to what `applyPlan` gave | Decision 5 of the owner: nothing. See "The store keeps the definitions without picks". |
| A pick whose record cannot be saved, and a record that a start cannot read | "A pick is saved before it takes effect", and decision 7 of the owner. |
| Where the record is kept, when its file comes into being, and how a record of another document is told | Decision 6 of the owner, "The file of the record lies beside the file of the document", and "The record states a fingerprint of the stored definitions". |
| The name of the operation behind Reset | `resetPicks()`. See "The store gets five methods that pick and one that takes the picks back". |

## Goals / Non-Goals

**Goals:**

- After a relaunch, a picked setting is what it was picked to be, and every other setting is what a start without picks gives.
- A pick never touches the file of the definitions document, and a start writes nothing.
- A pick is all or nothing: it counts only when the storage holds it.
- An import stays one commit. There is no state in which the definitions of a new document and the picks of an old one count together. That holds also for picks that were left behind for the very document that is imported.
- `applyPlan(_:)`, `applyPlan(named:)`, and `importDocument(_:)` keep their signatures. For a store without picks, they behave as before.
- No new package dependency, and iOS 15 as the floor.

**Non-Goals:**

- A way for a screen to learn that the definitions changed, and a public way to read which settings are picked. Both belong to the change that builds screens.
- Taking back one pick. All picks are taken back at once.
- Picks of anything but the three settings: the enabled twist configuration, the error scenario, and the real URL of a service.
- A report of the picks that a start applied or left out.
- Reading a record of another format version. Such a record is not used.
- Following `mockey-kt` where an update of a service puts a designation that names nothing right. A pick changes the picked setting only.

## Decisions

What lasts, and what changes it:

```
definitions document
      |
      | importDocument: read, save as read, drop the record
      v
+----------------------------------+      +--------------------------+
| storage: definitions as imported |      | storage: record of picks |
+----------------------------------+      +--------------------------+
      |                                       |              ^
      | a start                               | a start      | a pick, a picked plan,
      v                                       |              | resetPicks: saved first
  apply the default plan                      |              |
      |                                       v              |
      +-------------------------------> apply the picks      |
                                              |              |
                                              v              |
+-------------------------------------------------------------------+
| store: the current definitions, the definitions without picks,    |
|        and the picks                                              |
+-------------------------------------------------------------------+
      ^                                       |
      | applyPlan: in memory,                 | one value and its revision
      | nothing is saved                      v for each request
                                           engine
```

### The store keeps the definitions without picks

The store holds three values where it held one: the current definitions, the definitions as they would be without any pick, and the picks. "Loaded" stands for the definitions of the storage with their default plan applied.

| Operation | Current definitions | Definitions without picks | Picks | Storage |
|---|---|---|---|---|
| A start | Loaded, with the picks applied | Loaded | Those of the record, when it fits | Nothing is written |
| `importDocument(_:)` | Loaded | Loaded | None | The definitions are saved, and the record is removed |
| `applyPlan` | The plan is applied | The plan is applied | Unchanged | Nothing |
| A pick | The setting is changed | Unchanged | The pick is added | The record is saved |
| `pickPlan` | The plan is applied | Unchanged | The settings of the items are added | The record is saved |
| `resetPicks()` | The definitions without picks | Unchanged | None | The record is removed |

Changes take effect in the order in which they are made, so the current definitions are what the last change left. A plan that is applied after a pick therefore changes the picked setting, as `applyPlan` has always changed its services. The definitions without picks follow every plan and no pick, which is all that `resetPicks()` needs: it makes them current.

That keeps the fourth decision of the `apply-plans` change, that no operation leads back to the state of a launch. `resetPicks()` leaves what a plan gave, so it leads back to that state only for a store to which no plan was applied.

*Alternatives:* A reset that makes the stored definitions with their default plan current needs no second value, and it is what `reload()` of `mockey-kt` does. It would undo what `applyPlan` did, against decision 5 of the owner. Keeping a list of the applied plans and applying them again would give the same result as the second value, with more to hold and more to do.

### A pick remembers the picked setting only

The picks hold, for each service that has one, up to three settings: a default scenario, a response mode, and a delay. Each is there only when it was picked. A later pick of the same setting replaces the earlier one, and a pick of another setting is added. Applying the picks sets exactly those settings.

Two things follow, and `README.md` says both:

- A plan that code applied after a pick changes the picked setting until the app ends. The pick counts again at the next start.
- A setting that was not picked is what the default plan and the document give at the next start, also when a plan that code applied had changed it before.

*Alternatives:* Remembering all three settings of a service as they are after the pick would bring back the row that a screen shows. A plan that code applied would then be remembered through a later pick for the same service, and the requirement that the settings of a plan are gone after a start would need an exception.

### A pick is saved before it takes effect

A pick is one step on the actor: it finds the service, works out the picks and the definitions that the pick gives, encodes the record, gives the record to the storage, and only then makes the new values current and raises the revision. When the storage fails, the pick throws the `StorageFailure`, and nothing has changed. `pickPlan` and `resetPicks()` follow the same order. That is the rule that an import follows for its document.

Every pick writes the whole record, which holds all picks. A record that could not be read is therefore replaced by the first pick after it.

### The picks are an internal value, and applying them is a pure function

The picks are an internal, `Hashable`, and `Sendable` value. An internal function takes definitions and picks and returns the definitions with the picks applied, as the function of the `apply-plans` change does for a plan. The store calls it at a start, and its tests need no store.

The function finds a service by its identifier and takes the first of several, as the lookups by identifier that exist do. It leaves out a pick for a service that the definitions do not hold, and it leaves out a default scenario that is no scenario of its service, while the other settings of that service count. Neither happens for a record that fits its definitions. A record names a scenario only inside the entry of its service, so a scenario is always named together with its service, as the universal error scenario of the settings names its scenario.

### Picking a plan applies the plan and derives the picks from the same pass

`pickPlan` finds the plan as `applyPlan` does. The internal function that applies a plan also tells which settings it gave to which service: for every item that was not skipped, the identifier of the service, the response mode, the delay, and the identifier of the scenario when the item names one of the service. The store adds those to the picks in the order of the items, so the last of several items for one service counts, as it does for the definitions. The report is the `PlanApplyReport` that `applyPlan` returns.

*Alternatives:* Remembering the identifier of the plan and applying the plan again at a start would keep the record smaller. It could not be mixed with picks of single settings without remembering the order of everything that was picked.

### The store gets five methods that pick and one that takes the picks back

```swift
// DefinitionStore
@discardableResult
public func pickDefaultScenario(_ scenario: ScenarioID, for service: ServiceID) throws -> Service
@discardableResult
public func pickResponseMode(_ responseMode: ResponseMode, for service: ServiceID) throws -> Service
@discardableResult
public func pickDelay(milliseconds: Int, for service: ServiceID) throws -> Service
@discardableResult
public func pickPlan(_ id: PlanID) throws -> PlanApplyReport
@discardableResult
public func pickPlan(named name: String) throws -> PlanApplyReport
@discardableResult
public func resetPicks() throws(StorageFailure) -> Definitions
```

A pick of a setting returns the service as it is after the pick, as an update of a service does in `mockey-kt`. `resetPicks()` returns the current definitions, as `importDocument(_:)` does. A caller can discard each result.

Two errors are new, and both are public, `Hashable`, and `Sendable`, as `PlanNotFound` is. `ServiceNotFound` states the identifier that no service has, and its description is the sentence of `mockey-kt`, `No service has the identifier svc-gone.` `ScenarioNotFound` states the identifier that no scenario of the service has, and the identifier of that service. Its description is `The service has no scenario with the identifier scn-gone.`, which is the sentence of `mockey-kt` as well.

| Method | Errors |
|---|---|
| `pickDefaultScenario(_:for:)` | `ServiceNotFound`, `ScenarioNotFound`, `StorageFailure` |
| `pickResponseMode(_:for:)` and `pickDelay(milliseconds:for:)` | `ServiceNotFound`, `StorageFailure` |
| `pickPlan(_:)` and `pickPlan(named:)` | `PlanNotFound`, `StorageFailure` |
| `resetPicks()` | `StorageFailure` |

The methods that pick throw more than one kind of error, so they are declared `throws`, as `importDocument(_:)` is, and their documentation names the errors. `resetPicks()` fails in one way only, and it says so in its signature.

A pick takes any delay. The `scenario-responses` capability already says that a delay that is not greater than 0 is none, and a document can state such a delay as well.

The operation behind a Reset action is `resetPicks()`. `reset()` would promise what it means in `mockey-kt`, which removes every definition. `reload()` would be wrong as well: the storage holds the picks, so loading again would bring them back.

*Alternatives:* One method that takes a value for what is picked would give three different things one name at the place of the call. A parameter of `applyPlan` that asks for the plan to be remembered would give that method a second way to fail, against decision 3 of the owner.

### `DefinitionStorage` keeps the record as bytes that it does not read

```swift
// DefinitionStorage
func loadPickRecord() throws(StorageFailure) -> Data?
mutating func savePickRecord(_ record: Data?) throws(StorageFailure)
```

`loadPickRecord()` returns the record that the storage was given last, or `nil` when it holds none. `savePickRecord(_:)` stores a record in the place of the one that the storage holds, and `nil` removes it. Both are requirements without a default, which is decision 6 of the owner: a storage of an app does not compile until it has them, and no storage forgets picks without its author knowing.

The record passes through the storage as bytes. The store alone writes and reads them, so the form of the record stays internal and can change without a change of the public API. A storage of an app has to keep the bytes and give them back, wherever it keeps its definitions.

`InMemoryDefinitionStorage` keeps the bytes in memory. A store that is created without a storage therefore has picks that last as long as the process, and it touches no file.

*Alternatives:* The same two methods with defaults that keep no record would break nothing, and a storage that left them out would lose picks at the end of the process without a word. A second storage for the record, passed to the store beside the first, would leave the protocol as it is and leave it to the app to put the two files side by side. A public type for the picks in the place of bytes would make the form of the record public API, and a storage of an app would need a way to write it.

### The file of the record lies beside the file of the document

`FileDefinitionStorage` keeps the record in the directory of its file, under the name of that file with `.picks` in front of the extension: `definitions.json` gives `definitions.picks.json`, and a name without an extension gets `.picks` at its end. A new public property, `pickRecordURL`, states the place, so that an app can give that file the protection and the backup setting that it gives to the file of the document.

The file is written beside its place and moved there in one step, as the file of the document is. It comes into being with the first pick, and removing the record deletes it. Removing a record that does not exist succeeds. Loading gives `nil` for a file that does not exist, and a `StorageFailure` that names the file when it cannot be read.

The file of the document is never written for a pick, so it stays one definitions document and byte-identical.

### The record states a fingerprint of the stored definitions

The record is a JSON text in UTF-8 with three members: the format version of the record, which is 1, the fingerprint of the definitions that the picks were made for, and the picks, one entry for each service with its picked settings. It is written as a definitions document is: with sorted keys, indented, and with a line feed at its end. The entries are in the order of the identifiers of their services, so equal picks for the same definitions give the same bytes.

The fingerprint is the SHA-256 digest, in hexadecimal, of the definitions document that `DefinitionsDocument.data(for:)` gives for the definitions that the storage holds. Equal definitions give equal bytes there, so they give one fingerprint, whatever a storage keeps them in. The store works the fingerprint out when it loads definitions and when it imports a document, and it keeps it for the picks that follow. SHA-256 comes from CryptoKit, which is a system framework and no package dependency.

A start uses a record only when its fingerprint is that of the definitions that the storage holds. This is what makes an import one commit, although it touches two files:

1. The import reads the document. A document that is refused changes nothing.
2. It looks at the record that the storage holds, as "Reading a record never fails" describes it. A record that states the fingerprint of the imported definitions, while the storage holds other definitions, was left behind. The import removes it. When that fails, the import fails, and nothing has changed.
3. It saves the definitions. When that fails, the current definitions, the picks, and the stored definitions are as they were. A record that the second step removed stays removed, which loses nothing, because it counted for nothing.
4. It removes the record. When the definitions changed, the save was the commit: the record states another fingerprint and counts no more, so a failure to remove it is ignored. When the definitions are the ones that the storage held before, the record would still count, so the removal has to succeed. When it fails, the import fails, and nothing has changed, because the saved definitions are the same.
5. It makes the definitions of the document with their default plan current, without picks.

An app that is ended between the third and the fourth step therefore starts with the definitions of the new document and without picks. When the document is the one that the storage held before, such a start is the one from before the import: the same definitions, with their picks.

A record is left behind in three ways: an import is cut off between its third and its fourth step, an import cannot remove the record in its fourth step, or the stored document is replaced while the app is not running. Such a record counts for nothing while the storage holds other definitions, and no start uses it. It would count again as soon as the storage holds the definitions that it was made for, which is what an import of that document does. That is decision 8 of the owner, and it is why the second step comes before the save: a record that fits the imported definitions is gone before the storage holds them, so neither an end of the app nor a failure of the storage leaves the two together. The second step leaves the record of the store alone. That record states the fingerprint of the definitions that the storage holds, and the fourth step removes it.

*Alternatives:* Removing the record of the store before the definitions are saved loses the picks when the save fails, which is what a full disk does. A record that was left behind holds no pick that counts, so removing it first loses nothing. Removing such a record after the save, as the fourth step removes the record of the store, would leave it beside the definitions that it fits when the app is ended in between, and a removal that fails after the save cannot fail the import anymore without leaving the new definitions in the storage. A record without a fingerprint would count for a newer export of the same server, whose services have the same identifiers. Keeping the picks in the file of the document would make that file something else than a definitions document.

### Reading a record never fails

At a start, the store asks its storage for the record and decodes it. A storage that throws, bytes that are no record, a format version other than 1, and a fingerprint of other definitions all give the same result: no picks. The store writes nothing at a start, so such a record stays as it is until a pick, an import, or `resetPicks()` replaces or removes it. An older version of the package therefore leaves the record of a newer one alone.

This is decision 7 of the owner, and it is the rule that the default plan follows: nothing that is applied on top of the stored definitions keeps a store from starting. The reader of a definitions document stays as strict as it is.

An import looks at the record with the same reader, before it saves its definitions. Only a record that this reader gives, and that states the fingerprint of the imported definitions, is removed in that step. A storage that throws, bytes that are no record, and a format version other than 1 are not known to count, so the import goes on, and the step after the save removes the record as it does for every import. A record that cannot be read therefore keeps no document from being imported, which is the second half of decision 8 of the owner.

### The engine follows the revision

`MockeyEngine` does not change. The revision rises with every pick, with every picked plan, and with `resetPicks()`, also when nothing changes, as it does for a plan that was applied. The engine compiles again for a revision that it has not seen.

### Rules and cases of `mockey-kt`

A pick follows the update of a service in `mockey-kt` in what it checks: the service has to exist, and a default scenario has to be a scenario of that service. Four of its cases are taken over: `theDefaultScenarioIsDesignatedWithTheService` and `onlyAScenarioOfTheServiceCanBeItsDefaultScenario` of `definitions/ScenarioChangesTest.kt`, and `anUpdateChangesOnlyWhatItSets` and the half about an update of `aServiceThatDoesNotExistIsNeitherUpdatedNorDeleted` of `definitions/ServiceChangesTest.kt`. The record, the fingerprint, and taking the picks back have no counterpart there, and their cases follow the scenarios of the specs.

One thing is not taken over. An update of a service in `mockey-kt` puts the earliest scenario in the place of a default scenario that names nothing. A pick leaves such a designation as the document states it, as a plan does here. The answers are the same, because a designation that names nothing is resolved when a request is answered.

### Folders and names

The picks, the function that applies them, the record with its fingerprint, and the two errors go into a new folder `Picks` beside `Plans`. The changes of the store and of the storages stay in `Storage`. Two types become public, `ServiceNotFound` and `ScenarioNotFound`, with six methods of `DefinitionStore`, two requirements of `DefinitionStorage`, and one property of `FileDefinitionStorage`.

## Risks / Trade-offs

- [A storage that an app supplies no longer compiles] → The compiler names the two missing methods. `CHANGELOG.md` marks the change as breaking and shows the two methods for a storage that keeps the bytes in a property.
- [Picks are dropped without a word when their record cannot be read] → The owner decided that a record never keeps a store from starting. The state is the one that `resetPicks()` gives, and the record stays in its file.
- [A setting that nobody picked changes at the next start, when code had applied a plan] → That is what keeping picks and plans apart means. `README.md` says it where it describes picks.
- [Code that applies a plan at every launch overrides the picks for the services of that plan] → The picks stay in the record, and they count for every setting that the plan does not change. `README.md` says that a plan in code is applied after the picks of a start.
- [A test on a store that keeps a file starts with the picks of an earlier session] → A test that imports its document drops them, a store without a storage has none, and a test can call `resetPicks()`.
- [The stored definitions and the record are two files] → The fingerprint ties the record to its definitions, and an import commits with one write.
- [A stored document that was changed by hand loses its picks] → The record belongs to the definitions that it was made for. Importing the changed document says the same thing in the open.
- [A record that could not be removed after an import stays as a file] → It states the fingerprint of other definitions, so it does not count, and the next pick replaces it. An import of the definitions that it was made for removes it before it saves them.
- [An import fails because of a record] → That happens only when a record would count for the imported definitions and the storage cannot remove it. Nothing has changed then, and the failure of the storage says what could not be removed. An import that succeeded instead would bring back picks that an earlier import had dropped.
- [A record that the storage can neither give nor remove when a document is imported, and that it gives at a later start] → The import goes on, by decision 8 of the owner. Such a record counts at that start only when it was made for the very definitions that were imported. A storage in that state fails in more ways than this one, and `resetPicks()` removes the record as soon as the storage can.
- [A document that gives one identifier to several services] → A pick counts for the first, as the specs say. A server writes no such document.
- [The form of the record changes in a later version] → A record of another format version is not used, so the picks are lost once. That is acceptable for a record that `resetPicks()` throws away.
- [The record names services and scenarios by their identifiers] → It holds no URL, no header, and no body. It lies beside the document, which holds all of them, and `pickRecordURL` lets an app treat both files alike.
- [The fingerprint needs CryptoKit] → It is part of the system from iOS 13 on. The task that adds the fingerprint verifies that the package builds on a Mac and for iOS.
- [Public API is hard to take back] → The picks, the record, and the functions that do the work stay internal.

## Migration Plan

No stored file changes. A definitions file that an earlier version wrote is read as before, and a store that finds no record starts as it does today. The record comes into being with the first pick.

A storage that an app supplies gets the two new methods. A storage that keeps its definitions in memory keeps the bytes in a property. One that keeps them elsewhere stores the bytes at that place and removes them for `nil`.

Going back means reverting the change. A record that is left behind is a file that the earlier version does not know, and it has no effect there. It can be deleted.

## Open Questions

- Whether the screens need to read which settings are picked, for example to mark a row or to enable a Reset action. The change that builds the screens answers that, and it can add a public way to read the picks without a change to what is specified here.
