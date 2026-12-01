# service-plans Specification

## Purpose

Defines how a service plan is applied: what a plan changes of the services that its items name, what becomes of an item that names no service or no scenario, what the report of an applied plan states, which plan a caller can apply, which plan is the default plan and when it is applied, and how long an applied plan lasts.

## Requirements

### Requirement: Applying a plan
Applying a plan SHALL, for each item whose service name equals the name of a service of the current definitions, set the delay and the response mode of that service to the values of the item, and set its default scenario to the scenario of that service whose name equals the scenario name of the item. Name comparisons SHALL ignore letter case and surrounding whitespace.

#### Scenario: Services are put into the state of the plan
- **GIVEN** a plan item for `Customers` with the scenario name `gold`, the mode static, and a delay of 0, and the service `Customers` is in proxy mode with the default scenario `silver` and a delay of 250 ms
- **WHEN** the plan is applied
- **THEN** `Customers` is in static mode with the default scenario `gold` and a delay of 0

#### Scenario: Services outside the plan are untouched
- **GIVEN** a plan with an item for `Customers` only
- **WHEN** the plan is applied
- **THEN** every other service is as it was before, and the definitions list the services in the same order

#### Scenario: Names in another letter case and with whitespace around them
- **GIVEN** a plan item with the service name ` CUSTOMERS ` and the scenario name ` Gold `, and the service `Customers` has the scenario `gold`
- **WHEN** the plan is applied
- **THEN** `Customers` has the response mode and the delay of the item, and `gold` is its default scenario

### Requirement: Items without a scenario name
An item that states no scenario name SHALL give its service the response mode and the delay of the item, and it SHALL leave the default scenario of that service as it is. The report SHALL name nothing for such an item.

#### Scenario: Item that states only a mode and a delay
- **GIVEN** a plan item for `Customers` with the mode dynamic, a delay of 100 ms, and no scenario name, and the service `Customers` has the default scenario `silver`
- **WHEN** the plan is applied
- **THEN** `Customers` is in dynamic mode with a delay of 100 ms, its default scenario is still `silver`, and the report names no item and no scenario name

### Requirement: Order of items and names that occur more than once
The items of a plan SHALL apply in their order, so that of several items for one service the last one counts. Of several services with the service name of an item, the one that the definitions list first SHALL get the settings of the item. Of several scenarios of that service with the scenario name of the item, the one that the service lists first SHALL become its default scenario.

#### Scenario: Several items for one service
- **GIVEN** a plan with two items for `Customers`: the first with the mode static and a delay of 100 ms, the second with the mode dynamic and a delay of 300 ms
- **WHEN** the plan is applied
- **THEN** `Customers` is in dynamic mode with a delay of 300 ms

#### Scenario: A later item that names no scenario of the service
- **GIVEN** a plan with two items for `Customers`: the first with the scenario name `gold` and the mode static, the second with the scenario name `platinum`, which `Customers` does not have, and the mode dynamic
- **WHEN** the plan is applied
- **THEN** `Customers` is in dynamic mode, its default scenario is `gold`, and the report names `platinum` as a scenario name that names no scenario

#### Scenario: Several services with one name
- **GIVEN** two services with the name `Customers`, and a plan item for `Customers` with the mode static
- **WHEN** the plan is applied
- **THEN** the service that the definitions list first is in static mode, and the other one is as it was before

#### Scenario: Several scenarios with one name
- **GIVEN** a service `Customers` with two scenarios that have the name `gold`, and a plan item for `Customers` with the scenario name `gold`
- **WHEN** the plan is applied
- **THEN** the scenario that the service lists first is the default scenario of `Customers`

### Requirement: Items that cannot be applied
When applying a plan, the system SHALL skip an item whose service does not exist, and SHALL leave the default scenario of a service unchanged when the service has no scenario with the scenario name of the item. It SHALL apply all other items, and it SHALL give a service the response mode and the delay of its item also when the scenario name of that item names no scenario.

#### Scenario: Missing service
- **GIVEN** a plan with items for `Customers` and for `Shipping`, and no service has the name `Shipping`
- **WHEN** the plan is applied
- **THEN** `Customers` has the settings of its item, and the report names the item for `Shipping` as skipped

#### Scenario: Missing scenario
- **GIVEN** a plan item for `Customers` with the scenario name `platinum`, the mode dynamic, and a delay of 70 ms, and `Customers` has no scenario of that name
- **WHEN** the plan is applied
- **THEN** `Customers` is in dynamic mode with a delay of 70 ms, its default scenario is unchanged, and the report names `platinum` as a scenario name that names no scenario

#### Scenario: Scenario of another service
- **GIVEN** a plan item for `Customers` with the scenario name `ok`, and only the service `Orders` has a scenario of that name
- **WHEN** the plan is applied
- **THEN** the default scenario of `Customers` is unchanged, and the report names `ok` as a scenario name that names no scenario

### Requirement: Report of an applied plan
Applying a plan SHALL give a report that states the plan that was applied, every item that was skipped, and every scenario name that named no scenario of its service, together with the name of that service as the service has it. A plan of which everything was applied SHALL give a report that names no item and no scenario name.

#### Scenario: Plan that was applied completely
- **GIVEN** a plan whose items all name a service and a scenario of that service
- **WHEN** the plan is applied
- **THEN** the report states the plan, and it names no item and no scenario name

#### Scenario: Plan with items that could not be applied
- **GIVEN** a plan with an item for `Shipping`, which is the name of no service, and an item with the service name `customers` and the scenario name `platinum`, which the service `Customers` does not have
- **WHEN** the plan is applied
- **THEN** the report states the plan, names the item for `Shipping` as skipped, and names the scenario name `platinum` together with the service name `Customers`

### Requirement: A plan changes only the settings of services
Applying a plan SHALL change nothing but the response mode, the delay, and the default scenario of the services that its items name. Every other attribute of those services, every other service, and every scenario, plan, twist configuration, and setting of the definitions SHALL stay as it is, and so SHALL the designation of the default plan.

#### Scenario: Plans and settings are unchanged
- **GIVEN** definitions with the plans `Gold path` and `Error path`, of which `Gold path` is the default plan, and with an enabled twist configuration
- **WHEN** `Error path` is applied
- **THEN** the definitions hold the same plans, twist configurations, and settings as before, and `Gold path` is still the default plan

#### Scenario: Other attributes of a service are unchanged
- **GIVEN** a service `Customers` with real URLs, tags, an error scenario, and three scenarios
- **WHEN** a plan with an item for `Customers` is applied
- **THEN** the service has the same identifier, real URLs, tags, error scenario, and scenarios as before

#### Scenario: Plan without items
- **WHEN** a plan without items is applied
- **THEN** the current definitions are the same as before, and the report names no item and no scenario name

### Requirement: Which plan is applied
A caller SHALL be able to apply a plan of the current definitions by its identifier or by its name. A name SHALL be compared without regard to letter case and surrounding whitespace, and of several plans with that name the one that the definitions list first SHALL be applied. When no plan of the current definitions has the identifier or the name, applying SHALL fail with an error that states the identifier or the name, and the current definitions SHALL be as they were before.

#### Scenario: Plan by identifier
- **GIVEN** the current definitions hold the plan `Gold path` with the identifier `plan-gold`
- **WHEN** the plan with the identifier `plan-gold` is applied
- **THEN** the items of `Gold path` are applied, and the report states `Gold path`

#### Scenario: Plan by name
- **GIVEN** the current definitions hold the plan `Gold path`
- **WHEN** the plan with the name ` gold PATH ` is applied
- **THEN** the items of `Gold path` are applied, and the report states `Gold path`

#### Scenario: Several plans with one name
- **GIVEN** the current definitions hold two plans with the name `Gold path`
- **WHEN** the plan with the name `Gold path` is applied
- **THEN** the plan that the definitions list first is applied

#### Scenario: Identifier that no plan has
- **WHEN** a plan is applied by the identifier `plan-gone`, which no plan of the current definitions has
- **THEN** applying fails with an error that states `plan-gone`, and the current definitions are as they were before

#### Scenario: Name that no plan has
- **WHEN** a plan is applied by the name `Silver path`, which no plan of the current definitions has
- **THEN** applying fails with an error that states `Silver path`, and the current definitions are as they were before

#### Scenario: Plan of definitions that were replaced
- **GIVEN** a document with the plan `Gold path` was imported, and a document without that plan was imported afterwards
- **WHEN** `Gold path` is applied by the identifier that it had
- **THEN** applying fails, because the current definitions do not hold the plan

### Requirement: Default plan
The default plan SHALL be the plan that the settings of the definitions designate. Definitions whose settings designate no plan, or a plan that the definitions do not hold, SHALL have no default plan. The system SHALL apply the default plan to definitions when it loads them: at startup to the definitions of its storage, before their picks, and after an import to the definitions of the imported document. Definitions without a default plan SHALL stay as they were loaded, but for their picks.

#### Scenario: Default plan at startup
- **GIVEN** a storage whose definitions hold `Customers` in dynamic mode, and whose default plan `Gold path` has an item for `Customers` with the mode static
- **WHEN** the system starts with that storage
- **THEN** `Customers` is in static mode in the current definitions

#### Scenario: Default plan after an import
- **GIVEN** a document in which `Customers` is in dynamic mode with a delay of 100 ms, and whose default plan `Gold path` has an item for `Customers` with the mode static and a delay of 250 ms
- **WHEN** the document is imported
- **THEN** `Customers` is in static mode with a delay of 250 ms in the current definitions, and the import gives its caller those definitions

#### Scenario: No default plan
- **GIVEN** a document with the plan `Gold path`, whose settings designate no default plan
- **WHEN** the document is imported
- **THEN** every service of the current definitions is as the document states it

#### Scenario: Designation that names no plan
- **GIVEN** a document whose settings designate the default plan `plan-gone`, which the document does not hold
- **WHEN** the document is imported
- **THEN** the import succeeds, every service of the current definitions is as the document states it, and the settings still designate `plan-gone`

#### Scenario: Default plan with an item that cannot be applied
- **GIVEN** a document whose default plan has an item for `Customers` and an item for `Shipping`, which the document does not hold
- **WHEN** the document is imported
- **THEN** the import succeeds, and `Customers` has the settings of its item

#### Scenario: Default plan and a pick at startup
- **GIVEN** a storage whose default plan `Gold path` puts `Customers` into static mode with a delay of 250 ms, and which holds the record of a pick that gave `Customers` a delay of 500 ms
- **WHEN** the system starts with that storage
- **THEN** `Customers` is in static mode with a delay of 500 ms in the current definitions

#### Scenario: No default plan and a pick at startup
- **GIVEN** a storage whose definitions designate no default plan and hold `Customers` in dynamic mode with a delay of 100 ms, and which holds the record of a pick that gave `Customers` a delay of 500 ms
- **WHEN** the system starts with that storage
- **THEN** `Customers` is in dynamic mode with a delay of 500 ms, and every other service is as the storage holds it

### Requirement: An applied plan is not saved
The system SHALL NOT save anything to its storage when a plan is applied, whether a caller applies the plan or the system applies the default plan at a load. The storage SHALL hold the definitions as they were imported, without the settings that a plan gave to services. A plan that is picked SHALL be remembered as picks, as the service-picks capability defines it, and not in the definitions of the storage.

#### Scenario: Storage after a caller applied a plan
- **GIVEN** a document was imported with a storage that records what it is given
- **WHEN** a plan is applied that changes a service
- **THEN** the storage has been given nothing since the import, and it holds the definitions of the document

#### Scenario: Storage after an import with a default plan
- **GIVEN** a document in which `Customers` is in dynamic mode, and whose default plan puts `Customers` into static mode
- **WHEN** the document is imported with a storage that keeps a file
- **THEN** `Customers` is in dynamic mode in the file, and in static mode in the current definitions

#### Scenario: Storage after a plan was picked
- **GIVEN** a document was imported with a storage that records what it is given
- **WHEN** a plan is picked that changes a service
- **THEN** the storage has been given a record of picks and no definitions since the import, and it holds the definitions of the document

### Requirement: How long an applied plan lasts
The settings that a plan gave to services SHALL last until another plan or a pick changes them, until a document is imported, or until the system ends. A plan that is applied later SHALL leave the services that it does not name as an earlier plan put them, and a pick SHALL leave every setting that it does not pick as a plan put it. Taking the picks back SHALL leave what a plan gave as it is.

#### Scenario: Two plans for different services
- **GIVEN** a plan with an item for `Customers` was applied, which put `Customers` into static mode
- **WHEN** a plan with an item for `Orders` only is applied
- **THEN** `Customers` is still in static mode

#### Scenario: Default plan applied again
- **GIVEN** the system started with the default plan `Gold path`, and the plan `Error path`, which names the same services, was applied afterwards
- **WHEN** `Gold path` is applied by its identifier
- **THEN** the services have the settings of `Gold path` again

#### Scenario: Import after a plan was applied
- **GIVEN** the plan `Error path` was applied, which put `Customers` into proxy mode
- **WHEN** a document without a default plan is imported in which `Customers` is in static mode
- **THEN** `Customers` is in static mode in the current definitions

#### Scenario: A pick after a plan was applied
- **GIVEN** a plan was applied that put `Customers` into proxy mode with a delay of 0
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** `Customers` has a delay of 500 ms, and it is still in proxy mode

#### Scenario: Picks taken back after a plan was applied
- **GIVEN** a plan was applied that put `Customers` into proxy mode, and the static mode was picked for `Orders` afterwards
- **WHEN** the picks are taken back
- **THEN** `Customers` is still in proxy mode
