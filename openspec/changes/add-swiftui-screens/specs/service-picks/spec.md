# Spec Delta

## ADDED Requirements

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
