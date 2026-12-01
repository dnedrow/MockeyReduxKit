# Spec Delta

## MODIFIED Requirements

### Requirement: Requests are handled under the current definitions
The engine SHALL handle a request under the current definitions of its store. An import SHALL take effect for the requests that are handed to the engine after the import has reported success, and a plan for the requests that are handed to the engine after the plan was applied. A pick SHALL take effect for the requests that are handed to the engine after the pick has reported success, and so SHALL taking the picks back.

#### Scenario: Request after an import
- **GIVEN** an engine for a store in which the static-mode service `Customers` answers with the body `silver`
- **WHEN** a document in which `Customers` answers with the body `gold` is imported, and a request for `Customers` is handled afterwards
- **THEN** the response has the body `gold`

#### Scenario: Request after a plan was applied
- **GIVEN** an engine for a store in which the static-mode service `Customers` has the default scenario `silver`, and a plan with an item for `Customers` that has the mode static and the scenario name `gold`
- **WHEN** the plan is applied, and a request for `Customers` is handled afterwards
- **THEN** the response is that of the scenario `gold`

#### Scenario: Request after a plan put a service into proxy mode
- **GIVEN** an engine for a store in which the static-mode service `Customers` has a scenario, and a plan with an item for `Customers` that has the mode proxy
- **WHEN** the plan is applied, and a request for `Customers` is handled afterwards
- **THEN** the result holds no response, and its outcome is that the service forwards its requests

#### Scenario: Store without definitions
- **GIVEN** an engine for a store whose definitions are empty
- **WHEN** a request is handled
- **THEN** the outcome is that no service matches

#### Scenario: Request after a pick
- **GIVEN** an engine for a store in which the static-mode service `Customers` has the default scenario `silver`, and it has the scenario `gold`
- **WHEN** `gold` is picked as the default scenario of `Customers`, and a request for `Customers` is handled afterwards
- **THEN** the response is that of the scenario `gold`

#### Scenario: Request after a start with a pick
- **GIVEN** `gold` was picked as the default scenario of the static-mode service `Customers` with a storage that keeps a file, whose document states the default scenario `silver`
- **WHEN** an engine is created for a store that starts with a storage for the same file, and a request for `Customers` is the first one that it handles
- **THEN** the response is that of the scenario `gold`

#### Scenario: Request after the picks were taken back
- **GIVEN** an engine for a store in which `gold` was picked as the default scenario of the static-mode service `Customers`, whose default scenario was `silver` before
- **WHEN** the picks are taken back, and a request for `Customers` is handled afterwards
- **THEN** the response is that of the scenario `silver`

### Requirement: One value of the definitions for one request
An engine SHALL be safe to use from many tasks at once. A request that is handled while a document is imported, a plan is applied, a pick is made, or the picks are taken back SHALL be handled entirely under the definitions from before that change or entirely under the ones from after it.

#### Scenario: Requests during imports
- **GIVEN** an engine that handles requests in several tasks
- **WHEN** two documents are imported in turns at the same time, which give the default scenario of a service different status codes and different bodies
- **THEN** every response has the status code and the body of one of the two scenarios, and none mixes parts of both

#### Scenario: Requests while plans are applied
- **GIVEN** an engine that handles requests for the service `Customers` in several tasks, which answers with its scenario `gold` in static mode, and two plans for `Customers`: one with the mode static and the scenario name `gold`, the other with the mode proxy and the scenario name `silver`
- **WHEN** the two plans are applied in turns at the same time
- **THEN** every result holds the response of `gold` or says that the service forwards its requests, and none holds the response of `silver`

#### Scenario: Requests while plans are picked
- **GIVEN** an engine that handles requests for the service `Customers` in several tasks, which answers with its scenario `gold` in static mode, and two plans for `Customers`: one with the mode static and the scenario name `gold`, the other with the mode proxy and the scenario name `silver`
- **WHEN** the two plans are picked in turns at the same time
- **THEN** every result holds the response of `gold` or says that the service forwards its requests, and none holds the response of `silver`
