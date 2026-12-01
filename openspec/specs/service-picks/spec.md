# service-picks Specification

## Purpose

Defines what a pick is: which settings of a service a caller can pick, how a plan is picked, what of a pick is remembered from one launch of an app to the next, how picks and the plans that a caller applies stay apart, how long a pick lasts, how a caller reads what is picked, and how all picks are taken back.

## Requirements

### Requirement: Picking a setting of a service
A caller SHALL be able to pick, for a service of the current definitions that it names by its identifier, a default scenario, a response mode, or a delay. A pick SHALL give the service the picked setting. It SHALL change nothing else: every other setting and attribute of that service, every other service, and every scenario, plan, twist configuration, and setting of the definitions SHALL stay as it is.

#### Scenario: A default scenario is picked
- **GIVEN** the service `Customers` is in static mode with the default scenario `silver` and a delay of 250 ms, and it has the scenario `gold`
- **WHEN** `gold` is picked as the default scenario of `Customers`
- **THEN** `gold` is the default scenario of `Customers`, and the service is still in static mode with a delay of 250 ms

#### Scenario: A response mode is picked
- **GIVEN** the service `Customers` is in proxy mode with the default scenario `silver` and a delay of 250 ms
- **WHEN** the static mode is picked for `Customers`
- **THEN** `Customers` is in static mode, its default scenario is still `silver`, and its delay is still 250 ms

#### Scenario: A delay is picked
- **GIVEN** the service `Customers` is in static mode with the default scenario `silver` and a delay of 250 ms
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** `Customers` has a delay of 500 ms, and it is still in static mode with the default scenario `silver`

#### Scenario: Everything else is unchanged
- **GIVEN** definitions with the services `Customers` and `Orders`, the plans `Gold path` and `Error path`, of which `Gold path` is the default plan, and an enabled twist configuration
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** `Customers` has the same identifier, real URLs, tags, error scenario, and scenarios as before, `Orders` is as it was, and the definitions hold the same plans, twist configurations, and settings as before

### Requirement: Which service and which scenario a pick names
A pick SHALL name a service of the current definitions, and the pick of a default scenario SHALL name a scenario of that service. A pick that names no such service or no such scenario SHALL fail with an error that states the identifier that names nothing, and the current definitions and the picks SHALL be as they were before. Of several services with one identifier, the pick SHALL count for the one that the definitions list first.

#### Scenario: Identifier that no service has
- **WHEN** a delay is picked for the service with the identifier `svc-gone`, which no service of the current definitions has
- **THEN** the pick fails with an error that states `svc-gone`, and the current definitions are as they were before

#### Scenario: Scenario of another service
- **GIVEN** the service `Orders` has the scenario `ok`, and the service `Customers` has no scenario with the identifier of `ok`
- **WHEN** `ok` is picked as the default scenario of `Customers`
- **THEN** the pick fails with an error that states the identifier of `ok`, and the default scenario of `Customers` is as it was before

#### Scenario: Identifier that no scenario has
- **WHEN** the scenario with the identifier `scn-gone`, which no scenario has, is picked as the default scenario of `Customers`
- **THEN** the pick fails with an error that states `scn-gone`, and the current definitions are as they were before

#### Scenario: Several services with one identifier
- **GIVEN** definitions in which two services have the identifier `svc-customers`
- **WHEN** a delay of 500 ms is picked for the service with the identifier `svc-customers`
- **THEN** the service that the definitions list first has a delay of 500 ms, and the other one is as it was before

#### Scenario: A pick that failed is not remembered
- **GIVEN** a document was imported with file storage
- **WHEN** a pick that names no service fails, and the app starts again with the same file
- **THEN** the current definitions equal the ones that the import gave

### Requirement: Picking a plan
A caller SHALL be able to pick a plan of the current definitions by its identifier or by its name, and the system SHALL find that plan as the service-plans capability finds a plan to apply. Picking a plan SHALL change the current definitions as applying that plan does, and it SHALL give the report that applying it gives. When no plan has the identifier or the name, picking SHALL fail with an error that states it, and the current definitions and the picks SHALL be as they were before.

#### Scenario: Plan picked by its name
- **GIVEN** the current definitions hold the service `Customers` with the scenario `silver`, and the plan `Error path`, whose item for `Customers` has the scenario name `silver`, the mode dynamic, and a delay of 70 ms
- **WHEN** the plan with the name ` error PATH ` is picked
- **THEN** `Customers` is in dynamic mode with the default scenario `silver` and a delay of 70 ms, and the report states `Error path`

#### Scenario: Plan picked by its identifier
- **GIVEN** the current definitions hold the plan `Error path` with the identifier `plan-error`
- **WHEN** the plan with the identifier `plan-error` is picked
- **THEN** the services that the plan names have the settings of their items, and the report states `Error path`

#### Scenario: Plan with items that cannot be applied
- **GIVEN** a plan with an item for `Shipping`, which is the name of no service, and an item for `Customers` with the scenario name `platinum`, which `Customers` does not have
- **WHEN** the plan is picked
- **THEN** `Customers` has the response mode and the delay of its item, and the report names the item for `Shipping` as skipped and `platinum` as a scenario name that names no scenario

#### Scenario: Plan that does not exist
- **WHEN** a plan is picked by the name `Silver path`, which no plan of the current definitions has
- **THEN** picking fails with an error that states `Silver path`, and the current definitions are as they were before

### Requirement: What the pick of a plan remembers
Picking a plan SHALL pick, for every service that gets the settings of an item, the response mode and the delay of that item. It SHALL pick the default scenario as well where the item names a scenario of its service. An item that is skipped SHALL pick nothing. An item that names no scenario of its service SHALL leave an earlier pick of the default scenario of that service as it is, and so SHALL an item without a scenario name.

#### Scenario: Start after a plan was picked
- **GIVEN** a document was imported with file storage, and the plan `Error path` was picked afterwards, whose item for `Customers` has the scenario name `silver`, the mode dynamic, and a delay of 70 ms
- **WHEN** the app starts again with the same file
- **THEN** `Customers` is in dynamic mode with the default scenario `silver` and a delay of 70 ms

#### Scenario: Item without a scenario name after a pick of the default scenario
- **GIVEN** `gold` was picked as the default scenario of `Customers` with file storage, and a plan was picked afterwards whose item for `Customers` has the mode dynamic, a delay of 100 ms, and no scenario name
- **WHEN** the app starts again with the same file
- **THEN** `Customers` is in dynamic mode with a delay of 100 ms, and its default scenario is `gold`

#### Scenario: Service that the plan does not name
- **GIVEN** a delay of 500 ms was picked for `Orders` with file storage, and a plan with an item for `Customers` only was picked afterwards
- **WHEN** the app starts again with the same file
- **THEN** `Orders` has a delay of 500 ms, and `Customers` has the settings of its item

### Requirement: Picks are remembered from one launch to the next
With file storage, the picks SHALL be there again when the app starts again with the same file. At startup the system SHALL apply the default plan of the stored definitions first and the picks after it. A picked setting SHALL then count in the place of the one that the default plan or the document gives, and every setting that was not picked SHALL be as a start without picks gives it.

#### Scenario: Start after a pick
- **GIVEN** a document was imported with file storage, and `gold` was picked as the default scenario of `Customers` afterwards
- **WHEN** the app starts again with the same file
- **THEN** `gold` is the default scenario of `Customers`, and everything else of the current definitions equals what the import gave

#### Scenario: A pick and the default plan
- **GIVEN** a document was imported with file storage, whose default plan `Gold path` puts `Customers` into static mode with the default scenario `gold` and a delay of 250 ms, and a delay of 500 ms was picked for `Customers` afterwards
- **WHEN** the app starts again with the same file
- **THEN** `Customers` is in static mode with the default scenario `gold`, and its delay is 500 ms

#### Scenario: Several picks for one service
- **GIVEN** the static mode was picked for `Customers` with file storage, and a delay of 500 ms was picked for it afterwards
- **WHEN** the app starts again with the same file
- **THEN** `Customers` is in static mode with a delay of 500 ms

#### Scenario: Picks for several services
- **GIVEN** `gold` was picked as the default scenario of `Customers` with file storage, and a delay of 500 ms was picked for `Orders` afterwards
- **WHEN** the app starts again with the same file
- **THEN** `gold` is the default scenario of `Customers`, and `Orders` has a delay of 500 ms

### Requirement: A pick is saved before it is acknowledged
A pick SHALL report success only after the storage holds it, and so SHALL the pick of a plan and taking the picks back. When the storage cannot store what was picked or taken back, the operation SHALL fail with an explanation, and the current definitions and the picks SHALL be as they were before.

#### Scenario: Acknowledged pick is in the storage
- **GIVEN** file storage
- **WHEN** a pick reports success
- **THEN** a system that starts with the same file has that pick

#### Scenario: Failed save is not applied
- **GIVEN** storage that cannot store picks, and the service `Customers` with a delay of 250 ms
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** the pick fails with an explanation, and `Customers` still has a delay of 250 ms

#### Scenario: Picks that cannot be taken back
- **GIVEN** a delay of 500 ms was picked for `Customers`, and the storage can store nothing anymore
- **WHEN** the picks are taken back
- **THEN** taking them back fails with an explanation, and `Customers` still has a delay of 500 ms

### Requirement: A plan that a caller applies is no pick
A plan that a caller applies, as the service-plans capability defines it, SHALL NOT be remembered, also not for a service that has a pick or gets one afterwards. Applying a plan SHALL change a picked setting in the current definitions as it changes any other. A pick SHALL remember the picked setting only, and not the other settings that its service has when the pick is made.

#### Scenario: Plan applied after a pick
- **GIVEN** a delay of 500 ms was picked for `Customers`
- **WHEN** a plan is applied whose item for `Customers` has a delay of 0
- **THEN** `Customers` has a delay of 0

#### Scenario: Start after a plan was applied over a pick
- **GIVEN** a delay of 500 ms was picked for `Customers` with file storage, and a plan was applied afterwards whose item for `Customers` has a delay of 0
- **WHEN** the app starts again with the same file
- **THEN** `Customers` has a delay of 500 ms

#### Scenario: Pick after a plan was applied
- **GIVEN** a document was imported with file storage, in which `Customers` is in static mode with the default scenario `gold`, the plan `Error path` was applied afterwards, which put `Customers` into proxy mode with the default scenario `silver`, and a delay of 500 ms was picked for `Customers` after that
- **WHEN** the app starts again with the same file
- **THEN** `Customers` has a delay of 500 ms, and it is in static mode with the default scenario `gold`

### Requirement: How long a pick lasts
A picked setting SHALL be remembered until another pick changes the same setting of the same service, until the picks are taken back, or until a document is imported. A pick of another setting of that service, and a pick for another service, SHALL leave it as it is.

#### Scenario: Later pick of the same setting
- **GIVEN** a delay of 500 ms was picked for `Customers` with file storage, and a delay of 0 was picked for it afterwards
- **WHEN** the app starts again with the same file
- **THEN** `Customers` has a delay of 0

#### Scenario: Pick of another setting
- **GIVEN** `gold` was picked as the default scenario of `Customers`
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** `gold` is still the default scenario of `Customers`

#### Scenario: Pick for another service
- **GIVEN** `gold` was picked as the default scenario of `Customers`
- **WHEN** a delay of 500 ms is picked for `Orders`
- **THEN** `gold` is still the default scenario of `Customers`

### Requirement: Taking all picks back
A caller SHALL be able to take all picks back. After that, no pick SHALL count: in the current definitions, every service SHALL have the settings that it would have if nothing had been picked since the definitions were loaded. What a plan that a caller applied since then gave to a service SHALL stay. The picks SHALL be gone for every later start as well.

#### Scenario: Picks are taken back
- **GIVEN** a document was imported whose default plan puts `Customers` into static mode with the default scenario `gold`, and afterwards `silver` was picked as the default scenario of `Customers` and a delay of 500 ms for `Orders`
- **WHEN** the picks are taken back
- **THEN** the current definitions equal the ones that the import gave

#### Scenario: A plan that was applied before a pick
- **GIVEN** the plan `Error path` was applied, which put `Customers` into proxy mode with a delay of 0, and a delay of 500 ms was picked for `Customers` afterwards
- **WHEN** the picks are taken back
- **THEN** `Customers` is in proxy mode with a delay of 0

#### Scenario: A plan that was applied after a pick
- **GIVEN** a delay of 500 ms was picked for `Customers` and the static mode for `Orders`, and a plan was applied afterwards whose only item puts `Customers` into proxy mode with a delay of 0
- **WHEN** the picks are taken back
- **THEN** `Customers` is in proxy mode with a delay of 0, and `Orders` is in the mode that it had before its pick

#### Scenario: Start after the picks were taken back
- **GIVEN** a document was imported with file storage, picks were made afterwards, and they were taken back
- **WHEN** the app starts again with the same file
- **THEN** the current definitions equal the ones that the import gave

#### Scenario: Nothing was picked
- **GIVEN** nothing was picked since the definitions were loaded
- **WHEN** the picks are taken back
- **THEN** the current definitions are as they were before

### Requirement: An import drops the picks
An import SHALL report success only after all picks are dropped: after it, no pick SHALL count in the current definitions, and none at a later start. That SHALL hold also when the imported document is the one that was imported before. When an import fails, the picks SHALL be as they were before the import.

#### Scenario: Import after picks
- **GIVEN** `gold` was picked as the default scenario of `Customers` with file storage
- **WHEN** a document is imported in which `silver` is the default scenario of `Customers`, and which designates no default plan
- **THEN** `silver` is the default scenario of `Customers`, also after the app starts again with the same file

#### Scenario: Same document imported again
- **GIVEN** a document was imported with file storage, and a delay of 500 ms was picked for `Customers` afterwards
- **WHEN** the same document is imported again
- **THEN** the current definitions equal the ones that the first import gave, also after the app starts again with the same file

#### Scenario: Refused document
- **GIVEN** a delay of 500 ms was picked for `Customers` with file storage
- **WHEN** a document with the format version 2 is imported
- **THEN** the import fails, and `Customers` has a delay of 500 ms, also after the app starts again with the same file

#### Scenario: Import that cannot be saved
- **GIVEN** a delay of 500 ms was picked for `Customers`, and the storage can store no definitions anymore
- **WHEN** a document is imported
- **THEN** the import fails, and `Customers` still has a delay of 500 ms

### Requirement: An import drops picks that were left behind for its document
The storage can still hold picks that were made for a document before another document took its place, such as after an import that was cut off. When that document is imported again, those picks SHALL NOT count again: the import SHALL drop them before the storage holds the definitions of the document. When it cannot drop them, the import SHALL fail with an explanation, and the current definitions, the picks, and the stored definitions SHALL be as they were before.

#### Scenario: Document imported again after an import that was cut off
- **GIVEN** a document in which `Customers` has a delay of 250 ms was imported with file storage, a delay of 500 ms was picked for `Customers`, and the app was ended while another document was imported, after the storage held the definitions of that document
- **WHEN** the app starts again with the same file, and the first document is imported again
- **THEN** `Customers` has a delay of 250 ms, also after the app starts again once more

#### Scenario: App ended while the document is imported again
- **GIVEN** the storage holds the definitions of one document, and the pick of a delay of 500 ms for `Customers` that was made for another document, in which `Customers` has a delay of 250 ms
- **WHEN** the app is ended while that other document is imported, after the storage held its definitions, and a system starts with what the storage holds
- **THEN** `Customers` has a delay of 250 ms

#### Scenario: Picks that were left behind cannot be dropped
- **GIVEN** the storage holds the definitions of a document in which `Customers` has a delay of 100 ms, and the pick of a delay of 500 ms for `Customers` that was made for another document, in which `Customers` has a delay of 250 ms, and the storage can drop no picks
- **WHEN** the document in which `Customers` has a delay of 250 ms is imported
- **THEN** the import fails with an explanation, and `Customers` has a delay of 100 ms, also in a system that starts with what the storage holds

### Requirement: Picks count for the definitions that they were made for
The system SHALL remember picks for the stored definitions that they were made for. At startup, picks that were remembered for other definitions than the ones that the storage holds SHALL NOT count, and they SHALL NOT keep the system from starting.

#### Scenario: Stored definitions were replaced while the app was not running
- **GIVEN** picks were made with file storage, and the file of the definitions was replaced with another definitions document while the app was not running
- **WHEN** the app starts with that file
- **THEN** the current definitions are those of the new document with their default plan applied, and no pick counts

#### Scenario: App ended during an import
- **GIVEN** picks were made with file storage, and the app was ended while another document was imported, after the storage held the definitions of that document
- **WHEN** the app starts again with the same file
- **THEN** the current definitions are those of that document with their default plan applied, and no pick counts

### Requirement: Picks that cannot be read
Remembered picks that the system cannot read at startup SHALL NOT keep it from starting: it SHALL start with the definitions of its storage, with their default plan applied, and without picks. That SHALL hold for a record of picks that is damaged and for one that a newer version of the system wrote. A start SHALL leave such a record as it is, and the next pick SHALL take its place. Such a record SHALL NOT keep a document from being imported either.

#### Scenario: Damaged record
- **GIVEN** file storage whose record of picks ends in the middle
- **WHEN** the system starts with that storage
- **THEN** the current definitions are those of the storage with their default plan applied, and the record is byte-identical

#### Scenario: Record of a newer version
- **GIVEN** file storage whose record of picks states a format version that the system does not read
- **WHEN** the system starts with that storage
- **THEN** the current definitions are those of the storage with their default plan applied, and the record is byte-identical

#### Scenario: A pick after a record that could not be read
- **GIVEN** a system that started with a record of picks that it could not read
- **WHEN** a delay of 500 ms is picked for `Customers`, and the app starts again with the same file
- **THEN** `Customers` has a delay of 500 ms

#### Scenario: Import with a record that cannot be read
- **GIVEN** a system that started with a record of picks that it could not read
- **WHEN** a document is imported
- **THEN** the import succeeds, and the current definitions are those of the document with their default plan applied

### Requirement: Picks take effect one at a time
The system SHALL make picks one after the other, and it SHALL make a pick before an import or an applied plan or after it, and never during it. A caller that reads the current definitions while a plan is picked or while the picks are taken back SHALL get either the definitions from before that change or the ones from after it, complete.

#### Scenario: Two picks at the same time
- **GIVEN** file storage
- **WHEN** the static mode and a delay of 500 ms are picked for `Customers` at the same time
- **THEN** `Customers` is in static mode with a delay of 500 ms, also after the app starts again with the same file

#### Scenario: Reading while a plan is picked
- **GIVEN** several tasks read the current definitions again and again
- **WHEN** a plan with items for the services `Customers` and `Orders` is picked at the same time
- **THEN** every read gives both services as they were before, or both with the settings of their items

#### Scenario: Reading while the picks are taken back
- **GIVEN** picks for the services `Customers` and `Orders`, and several tasks that read the current definitions again and again
- **WHEN** the picks are taken back at the same time
- **THEN** every read gives both services with their picks, or both without them

### Requirement: Reading the picks
A caller SHALL be able to read the picks that count: for each service that has a pick, the identifier of the service, which of its default scenario, its response mode, and its delay were picked, and the picked values. The picks SHALL state no setting that was not picked, and no service without a pick. A plan that a caller applies SHALL NOT change what the picks state. Reading SHALL change nothing.

#### Scenario: Pick of one setting
- **GIVEN** nothing is picked
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** the picks state a delay of 500 ms for `Customers`, no response mode and no default scenario for it, and nothing for any other service

#### Scenario: Several picks for one service
- **GIVEN** the static mode was picked for `Customers`
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** the picks state the static mode and a delay of 500 ms for `Customers`

#### Scenario: Later pick of the same setting
- **GIVEN** a delay of 500 ms was picked for `Customers`
- **WHEN** a delay of 0 is picked for `Customers`
- **THEN** the picks state a delay of 0 for `Customers`

#### Scenario: Nothing was picked
- **GIVEN** a document was imported, and nothing was picked since
- **WHEN** the picks are read
- **THEN** they state nothing

#### Scenario: A plan was picked
- **GIVEN** the service `Customers` with the scenario `silver`, and the plan `Error path` with an item for `Customers` that has the scenario name `silver`, the mode dynamic, and a delay of 70 ms, and with an item for `Shipping`, which is the name of no service
- **WHEN** `Error path` is picked
- **THEN** the picks state the default scenario `silver`, the dynamic mode, and a delay of 70 ms for `Customers`, and nothing else

#### Scenario: A plan was applied over a pick
- **GIVEN** a delay of 500 ms was picked for `Customers`
- **WHEN** a plan is applied whose item for `Customers` has a delay of 0
- **THEN** the picks still state a delay of 500 ms for `Customers`, and `Customers` has a delay of 0 in the current definitions

#### Scenario: The picks were taken back
- **GIVEN** a delay of 500 ms was picked for `Customers`
- **WHEN** the picks are taken back
- **THEN** the picks state nothing

#### Scenario: A document was imported
- **GIVEN** a delay of 500 ms was picked for `Customers`
- **WHEN** a document is imported
- **THEN** the picks state nothing

#### Scenario: Start with picks
- **GIVEN** `gold` was picked as the default scenario of `Customers` with file storage
- **WHEN** the app starts again with the same file
- **THEN** the picks state the default scenario `gold` for `Customers`

#### Scenario: Start with picks that were made for other definitions
- **GIVEN** picks were made with file storage, and the file of the definitions was replaced with another definitions document while the app was not running
- **WHEN** the app starts with that file
- **THEN** the picks state nothing

#### Scenario: A pick that failed
- **GIVEN** a delay of 250 ms was picked for `Customers`, and the storage can store nothing anymore
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** the pick fails, and the picks still state a delay of 250 ms for `Customers`

#### Scenario: Reading while a plan is picked
- **GIVEN** several tasks read the picks again and again
- **WHEN** a plan with items for the services `Customers` and `Orders` is picked at the same time
- **THEN** every read gives the picks as they were before the plan, or the picks of both services
