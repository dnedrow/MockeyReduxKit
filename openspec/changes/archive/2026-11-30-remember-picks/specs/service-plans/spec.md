# Spec Delta

## MODIFIED Requirements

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
