# Design

## Context

See `proposal.md` for the motivation. The model already holds what a plan is: `Plan`, `PlanItem`, and the designation of the default plan in `Settings`. A document is read with its plans, and the references of plan items are kept as the document states them. A `DefinitionStore`, which is an actor, holds the current definitions. Its only change is an import: it reads the document, saves the definitions, and makes them current, so the storage and the store hold the same definitions at all times. The store counts the imports that took effect in a revision, and a `MockeyEngine` compiles the definitions once for each revision.

The behavior comes from `mockey-kt` (Mockey Redux) at commit `dd3fabc`. These facts about it shape the design:

- Applying a plan is a pure function over one value of the definitions (`PlanChanges.applied`). It returns the changed definitions and a report.
- A plan item names its service and its scenario. A name is compared without regard to letter case and surrounding whitespace, and of several definitions with one name the first counts (`serviceNamed`, `scenarioNamed`, `planNamed`).
- The default plan is applied whenever definitions are loaded (`reload()`), which is what makes it the startup default.
- An engine of `mockey-kt` starts in read-only mode unless its options say otherwise, and so does a server. In that mode every change stays in memory, and nothing is saved. In writable mode every change is saved, also what a plan changed.
- The core applies a plan by its identifier. The server also lets a client name the plan, and it finds the plan by that name.

Four decisions come from the owner of the project:

1. Every launch of an app starts from the default plan. A plan that the app applied is not saved.
2. An import applies the default plan of its document.
3. Only a plan of the definitions can be applied. A plan that an app builds in code can come later, if it is required.
4. No operation leads back to the state of a launch. An app applies the default plan again by its identifier.

## Goals / Non-Goals

**Goals:**

- The services after a plan was applied are the ones that `mockey-kt` gives for the same definitions and the same plan.
- Every load ends in the same state, which depends on nothing but the stored definitions: those definitions with their default plan applied.
- Applying a plan writes nothing. It fails for one reason only: the plan does not exist.
- No change to a signature of the public API that exists, no new dependency, and iOS 15 as the floor.

**Non-Goals:**

- Managing plans: saving a plan from the current settings, creating, updating, and deleting a plan, designating the default plan, and the normal form in which `mockey-kt` stores a plan.
- Following the renames of services and scenarios in plan items. Nothing can be renamed here.
- Applying a plan that is no plan of the current definitions, such as one that an app builds in code.
- An operation that leads back to the state of a launch, as `reload()` of `mockey-kt` does.
- Saving what a plan changed, and a writable mode as `mockey-kt` has it.
- The last-used time of a plan, the tags of plans, and the tag filter.
- Keeping the report of the default plan that a load applied.
- What the interception of requests does with a service that a plan put into proxy mode.

## Decisions

Where the definitions are, and what changes them:

```
definitions document
      |
      | importDocument: read, then save as read
      v
+-----------------------------------+
| storage: definitions as imported  |
+-----------------------------------+
      |
      | a load: at startup, and after an import
      v
  apply the default plan (in memory)
      |
      v
+-----------------------------------+        applyPlan(id), applyPlan(named:)
| store: current definitions        | <----- in memory, nothing is saved
+-----------------------------------+
      |
      | one value and its revision for each request
      v
   engine
```

### The storage holds what was imported, and a plan changes the current definitions only

The storage is given the definitions of a document as the document states them, and nothing else. The current definitions are derived from them: a load applies the default plan, and a caller applies further plans. This follows from the first decision of the owner, and it is how an engine of `mockey-kt` behaves in read-only mode.

It gives up the rule that the storage and the store hold the same definitions. Nine requirements of `definition-storage` state that rule or rely on it, and their delta carries each of them whole. What changes in each:

| Requirement | What changes |
|---|---|
| Current definitions | A reader never sees a plan that is half applied. Two scenarios are new, and one says "the ones from after it" where it said "the definitions of the document". |
| Import replaces the current definitions | The default plan of the document is applied. The settings that a plan gave to services do not remain. One scenario is new, and one names a document without a default plan. |
| Imports take effect one at a time | The storage holds the definitions of the document, not the current ones. A plan is applied before an import or after it. One scenario is new. |
| Definitions survive a relaunch | The definitions after a start equal the ones that the import gave. What a plan changed since is gone. One scenario is new. |
| The stored file is a definitions document | The scenario compares the file with the imported document, not with the current definitions. |
| No partially written file | The scenario says what the file holds, and no longer what the current definitions are. |
| Loading at startup | The default plan is applied. One scenario is new: the file stays byte-identical. |
| Storage in memory | The scenario names a document without a default plan. |
| Replaceable storage | The storage is given the definitions of the document, and nothing when a plan is applied. |

*Alternatives:* Saving every plan, so that the store keeps its state across launches, was the other model that the owner weighed. It keeps the old rule, and it makes the choice of a debug screen last, but tests on a shared file start in the state of the test before them, and applying a plan could fail to save. A literal port of the writable mode of `mockey-kt` saves what a plan changed and applies the default plan at every start. A relaunch would then reset the services that the default plan names and leave the others as the last plan put them, which nobody would expect of an app.

### A load applies the default plan, and an import is a load

The store applies the default plan at its two loads. At startup it loads the definitions of its storage, applies their default plan, and saves nothing. For an import it reads the document, saves the definitions as read, applies their default plan, and makes the result current. `importDocument(_:)` returns that result. All of it is one step on the actor, so no reader and no request sees the definitions of a document without its default plan.

Applying a plan cannot fail: an item that names nothing is skipped. A default plan therefore never keeps a store from starting or an import from succeeding. Definitions whose settings designate a plan that they do not hold have no default plan, as an error scenario that names nothing is no error scenario.

*Alternatives:* An import that takes the document as it is would leave the default plan to the next launch, and the services would change at that launch without anyone doing anything. Saving the definitions with the plan applied would let the storage of a caller see plans, and the file would no longer be the document that was imported.

### Applying a plan is a pure function over definitions

An internal function takes definitions and a plan and returns the changed definitions with the report. It is a port of `PlanChanges.applied`, item by item: each item is applied to the result of the items before it. The lookups of a plan by identifier, a plan by name, the default plan, a service by name, and a scenario of a service by name are ported with it. The store calls the function and holds the result, and the tests of the function need no store.

A service is an immutable value with seventeen attributes, and a plan changes three of them. The model gets an internal way to copy a service with another response mode, delay, and default scenario. The attributes stay `let`, and nothing public is added to `Service`.

*Alternatives:* Making the three attributes `var` would let any caller change a service that it holds, and the model would no longer be the immutable value that the engine relies on.

### The store applies plans, and the engine follows the revision

`DefinitionStore` gets two methods, `applyPlan(_:)` for an identifier and `applyPlan(named:)` for a name. Both are synchronous on the actor, as `importDocument(_:)` is, so imports and plans take effect one after the other. The revision now counts every change that takes effect: an import, and a plan that was applied, also when the plan changed nothing.

`MockeyEngine` does not change. It reads the definitions with their revision once for each request, and it compiles again for a revision that it has not seen. A plan changes neither a URL pattern nor a rule set, but what is compiled holds the services, so compiling again is what keeps a request from being answered by a service as it was.

*Alternatives:* Operations on the engine, as `engine.plans` of `mockey-kt` has them, would put changes of the definitions into a type that holds none. A type of its own for the operations on plans would add a public name for two methods.

### Only a plan of the current definitions is applied, by its identifier or by its name

The store looks the plan up in the current definitions. A name is found as `planNamed` of `mockey-kt` finds it: without regard to letter case and surrounding whitespace, and the first of several. An identifier is exact, and a name is what a UI test knows. The identifiers of a document come from a server and say nothing to the author of a test.

Applying the default plan again needs no method of its own: the settings of the current definitions state its identifier.

### The report and the error are small public values

`PlanApplyReport` states the plan, the skipped items, and the scenario names that named no scenario, each as an `UnresolvedScenario` with the name of the service as the service has it and the scenario name as the item has it. Both types have the names and the members that they have in `mockey-kt`, and both are `Hashable` and `Sendable`. A caller can discard the report.

A plan that does not exist is an error, `PlanNotFound`, which states the identifier or the name that was asked for. Its description is the sentence of `mockey-kt` for an identifier, `No plan has the identifier plan-gone.`, and a like one for a name. The two methods throw nothing else, and they say so in their signatures.

A load gives its report to nobody. Whoever wants the report of the default plan applies it again: applying a plan twice gives the same definitions and the same report.

*Alternatives:* Returning no report for a plan that does not exist would let a test with a misspelled name pass in the wrong state. Keeping the report of the last load in the store would add state for a rare question. Returning the report from `importDocument(_:)` would change a signature for a diagnostic.

### Names are compared as the other ports compare them

`mockey-kt` compares names with `trim()` and `equals(ignoreCase = true)` of Kotlin. Here, whitespace is trimmed as Foundation defines it, and letter case is ignored with the comparison that method restrictions and header names already use. "Risks" names where the two differ.

### The tests take over the cases of `mockey-kt`, and the full fixture gets a second sample

The tests of the function follow `PlanApplicationTest`, of whose 17 cases 15 carry over. The other two need saving and deleting plans. The tests of the default plan at a load follow `EngineLoadingTest`, except for the case that saves what the plan changed.

`full.json` designates `Gold path` as its default plan, which puts `Customers` from dynamic mode with a delay of 100 ms into static mode with a delay of 250 ms. `Sample.full()` stays the definitions as the document states them, which is what the storage holds. A second sample gives them with the default plan applied, as `sampleWithPlanApplied` of `EngineLoadingTest` does, and the tests of the store compare the current definitions with it.

### Folders and names

The function, the lookups, the report, and the error go into a new folder `Plans` beside `Routing` and `Response`. The changes of the store stay in `Storage`. Three types become public: `PlanApplyReport`, `UnresolvedScenario`, and `PlanNotFound`.

## Risks / Trade-offs

- [An import no longer gives the definitions as the document states them] → `DefinitionsDocument.definitions(from:)` reads a document and applies nothing. `README.md` says when the default plan is applied.
- [The default plan overrides what a server had set by hand before it exported] → A server does the same at its next start. The owner decided that an import behaves as a launch does.
- [The current definitions and the storage differ] → The specs say which holds what. A storage of a caller is given documents only, so it needs to know nothing of plans.
- [A plan can put a service into proxy mode, and the mode of an item is proxy unless the item says otherwise] → The engine does not answer such a service, and the result says so. `README.md` names it. The change that adds interception decides what becomes of such a request.
- [A default plan whose items name nothing is applied silently at a load] → Applying it again by its identifier gives the report.
- [Several plans can have one name] → The first is applied, as in `mockey-kt`. An identifier is exact.
- [Whitespace outside ASCII] → Kotlin trims U+001C to U+001F, and Foundation does not. Foundation trims U+0085 and U+200B, and Kotlin does not. The tests pin spaces and tabs.
- [Letter case outside ASCII] → `STRASSE` and `straße` are one name here and two names in `mockey-kt`, which compares character by character. The tests pin ASCII letters. The earlier change accepted the same risk for the names of headers.
- [A request is answered in the state from before a plan when it was handed over before the plan was applied] → That is the rule for imports as well, and the specs state it.
- [Public API is hard to take back] → Two methods and three small types are added, and the function that does the work stays internal.
- [`mockey-kt` changes its behavior] → The commit that was ported is recorded with the fixtures. A later commit is taken over on purpose, with its tests.

## Migration Plan

No stored file changes. A file that an earlier version of the package wrote is a definitions document as before, and the next start applies its default plan in memory.

No signature changes. A caller that compared the result of an import with the definitions of the document gets another value for a document with a default plan, and it reads the document with `DefinitionsDocument.definitions(from:)` to get the definitions as stated.

Going back means reverting the change. Nothing new is written to a storage, so a stored file is as valid afterwards as it was before.
