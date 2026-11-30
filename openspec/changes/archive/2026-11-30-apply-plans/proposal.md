# Proposal

## Why

A definitions document can hold plans, and it can designate one of them as the default plan. MockeyReduxKit reads and keeps both, but nothing applies them: a service answers as the document states it, where a Mockey Redux server (`mockey-kt`) puts it into the state of the default plan after it has loaded its definitions. `README.md` names that gap, and both earlier changes left it to the change that adds plans.

Plans are also how an app changes its mocks while it runs. A UI test or a debug screen applies the plan `Error path`, and the services that the plan names answer accordingly. Without plans, the only way to change how a service answers is to import another document.

## What Changes

- Apply a plan to the current definitions, as `mockey-kt` does. Each item of the plan gives the service that it names its response mode, its delay, and its default scenario. Services and scenarios are found by their names, without regard to letter case and surrounding whitespace.
- Report what could not be applied: the items whose service does not exist, and the scenario names that name no scenario of their service. Everything else of the plan is applied.
- Let a caller apply a plan of the current definitions by its identifier or by its name. Applying a plan that does not exist is an error, and nothing changes.
- Apply the default plan whenever definitions are loaded: when a store starts with the definitions of its storage, and after a document was imported. **BREAKING**: an import of a document with a default plan gives the definitions with that plan applied. Before, it gave the definitions as the document states them.
- Keep the effect of a plan in memory. Nothing is saved when a plan is applied, also not when the default plan is applied at a load. Every launch of an app therefore starts from the default plan, and a plan that the app applied lasts until another plan changes its services, until a document is imported, or until the app ends. **BREAKING**: the storage holds the definitions as they were imported, which are no longer the current definitions in every case.
- Let the engine handle the requests after a plan was applied in the state of that plan. No request and no reader sees a plan that is half applied.
- Describe plans in `README.md`.

These stay out of this change, and `design.md` lists them as non-goals: managing plans (saving a plan from the current settings, creating, updating, and deleting a plan, and designating the default plan), following the renames of services and scenarios in plan items, applying a plan that an app builds in code, an operation that leads back to the state of a launch, and saving the effect of a plan.

## Capabilities

### New Capabilities

- `service-plans`: How a plan is applied: what it changes of the services that its items name, what becomes of an item that names no service or no scenario, what the report states, which plan a caller can apply, which plan is the default plan and when it is applied, and how long an applied plan lasts.

### Modified Capabilities

- `definition-storage`: The current definitions are no longer always what the storage holds. At startup and after an import, they are the definitions of the storage with their default plan applied, and the storage keeps the definitions as they were imported. The requirements and the scenarios that equate the two change, and a reader of the current definitions never sees a plan that is half applied.
- `request-handling`: A plan that was applied takes effect for the requests after it, as an import does, and a request that is handled while a plan is applied sees the definitions from before the plan or the ones from after it.

## Impact

- **Public API**: `DefinitionStore` gets two methods that apply a plan, one by identifier and one by name. New types state the report of an applied plan and the error of a plan that does not exist. `importDocument(_:)` keeps its signature, and it returns the definitions with the default plan applied.
- **`MockeyEngine`**: its API does not change. It follows a plan that was applied as it follows an import.
- **Storage**: a storage is given the definitions of an imported document, as before, and nothing else. A storage of a caller therefore sees no plan.
- **Tests**: new suites for applying a plan, for the default plan, and for plans in the store and in the engine. Their cases follow the scenarios of the specs, which are taken over from the spec `service-plans` and the tests `PlanApplicationTest` and `EngineLoadingTest` of `mockey-kt` at commit `dd3fabc`. The tests of the store that compare an import of `full.json` with the definitions of that document change, because the default plan of `full.json` changes the service `Customers`.
- **Documentation**: `README.md` no longer says that no plan is applied. It shows how to apply a plan, and it says when the default plan is applied and how long a plan lasts.
- **`Package.swift`**: no new dependency, and iOS 15 stays the floor.
- **`mockey-kt`**: is not changed. Its behavior for applying a plan becomes behavior that this package follows.
- **Known difference**: in writable mode, `mockey-kt` saves what a plan changes, and the next start applies the default plan on top of that. This package has no such mode. It saves nothing of a plan, as `mockey-kt` does in read-only mode, which is the mode that an engine and a server start in.
