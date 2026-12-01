# Proposal

## Why

Whatever changes how a service answers ends with the app at the latest: the settings that a plan gave to services are gone at the next launch, and every launch starts from the default plan. That suits a UI test, which wants the same start every time. It does not suit a person at a debug screen. A choice that is made there is gone at the next launch, and the requests that an app sends while it launches are always answered in the state of the default plan, because nobody can reach a screen before they are sent. An app that wants more has to remember the choice itself and apply it in code at every launch.

`MockeyReduxUI` is meant for such screens, and it has none yet. Before a screen can be built, the engine needs what a screen calls: a way to change one service, which only a plan or an import can do so far, and a way to remember that choice from one launch to the next.

## What Changes

- Add the pick: a choice for one service that the store remembers. A pick gives a service another default scenario, another response mode, or another delay. Those are the settings that a plan gives to a service, and a pick changes nothing else.
- Let a plan be picked as well. Picking a plan gives every service that the plan names the settings of its item, as applying the plan does, and the store remembers them as picks.
- Keep the picks in a small record beside the stored definitions document, and not in it. The stored file stays the document as it was imported.
- Give `DefinitionStorage` two more requirements, with which a storage keeps the record and gives it back. **BREAKING**: a storage that an app supplies has to add them.
- Replay the picks whenever a store starts: it loads the definitions of its storage, applies their default plan, and then applies the picks of the record. A pick therefore survives a relaunch. A store without a file keeps its picks in memory, and they are gone when the process ends, as its definitions are.
- Drop the picks when a document is imported. The record belongs to the document that it was made for, so it refers to services and scenarios by their identifiers, and the definitions of a new document start from their default plan.
- Add the operation behind a Reset action. It takes all picks back, for the current definitions and for the launches after it.
- Leave `applyPlan(_:)` and `applyPlan(named:)` as they are. A plan that code applies stays in memory and is not remembered, so a test still starts from the default plan, and applying a plan still fails for one reason only.
- Let the engine handle the requests after a pick in the state of that pick. No request and no reader sees a pick that is half done.
- Describe picks in `README.md`.

These stay out of this change: screens in `MockeyReduxUI`, which a later change builds on the operations of this one; picking which twist configuration is enabled; remembering a plan that was applied with `applyPlan`; and carrying picks over to another document.

These points are open, and `design.md` decides them:

- What a pick remembers of its service: all three settings as they are after the pick, or only the one that was picked. The two differ when a plan that code applied has changed the service before.
- What taking the picks back does to the settings that `applyPlan` gave to services since the launch.
- What becomes of a pick whose record cannot be saved, and what a start does with a record that it cannot read.
- Where the record is kept in the API: `DefinitionStorage` gets more requirements, or a second storage stands beside it. With that, when the file of the record comes into being, and how a record is told from one that belongs to another document, such as after an import that was cut off between the two files.
- The name of the operation behind Reset. In `mockey-kt`, `reset()` removes every definition, and `reload()` is what leads back to the stored definitions.

These points are known already, and `design.md` takes them over:

- The record names a scenario together with its service. An identifier of a scenario is distinct only among the scenarios of its service, which is all that the file storage of `mockey-kt` requires of it. The universal error scenario of the settings names its scenario in the same way.
- When a document gives one identifier to several services, a pick counts for the one that the definitions list first. Neither the reader of this package nor the reader of `mockey-kt` refuses such a document, though a server keeps identifiers distinct where it saves and merges definitions. The lookups by identifier that exist count the first as well.

## Capabilities

### New Capabilities

- `service-picks`: What a pick is and what it changes of a service, which services and scenarios can be picked, how a plan is picked, how picks are remembered and replayed when a store starts, how long a pick lasts, and how all picks are taken back.

### Modified Capabilities

- `definition-storage`: A start makes more than the stored definitions with their default plan current: the picks of the record are applied after the default plan. The requirements for loading at startup and for surviving a relaunch change with that. An import also drops the picks, a document that is refused leaves them as they were, and a reader of the current definitions never sees a pick that is half done. The stored file still holds nothing but the definitions document.
- `service-plans`: The settings that a plan gave to services last until a pick changes them as well. The default plan is applied before the picks when a store starts.
- `request-handling`: A pick takes effect for the requests that are handed to the engine after it, as a plan does, and a request that is handled while a pick is made sees the definitions from before the pick or the ones from after it.

## Impact

- **Public API**: `DefinitionStore` gets the operations that make a pick, and the one that takes all picks back. New small types are likely, such as the error of a pick that names no service or no scenario, and `design.md` names them. `importDocument(_:)`, `applyPlan(_:)`, and `applyPlan(named:)` keep their signatures.
- **Storage**: A store that keeps a file keeps a second, small file beside it for the picks. `DefinitionStorage` gets two more requirements for the record, so a storage that an app supplies does not compile until it has them, which is **BREAKING** for that app. `FileDefinitionStorage` gets a property that states the file of the record.
- **`MockeyEngine`**: Its API does not change. It follows a pick as it follows a plan.
- **`MockeyReduxUI`**: Does not change. Its screens come with a later change.
- **Tests**: New suites for picks, for the record, for a relaunch with picks, and for an import that drops them. What a pick does to a service follows the update of a service in `mockey-kt`, so four cases of its tests are taken over: the two of `ScenarioChangesTest` that designate a default scenario with its service, and the two of `ServiceChangesTest` for an update that changes only what it sets and for a service that does not exist. The record has no counterpart there, and its cases are new.
- **Documentation**: `README.md` describes picks, and it says anew how long a plan lasts and what a store keeps. `CHANGELOG.md` lists the change.
- **`Package.swift`**: No new dependency is expected, and iOS 15 stays the floor.
- **Stored files**: A definitions file that an earlier version wrote stays valid, and a store that finds no record starts as it does today.
- **`mockey-kt`**: Is not changed. Its rules for updating a service become rules that a pick follows: only a scenario of the service can become its default scenario, and a service with scenarios always has one.
- **Known difference**: What a pick does to a service is a service update in `mockey-kt`. Remembering it is what differs. A server remembers such a change by saving its definitions, which it does in writable mode only. This package keeps the stored document as it was imported, and it remembers picks beside it.
