# request-handling Specification

## Purpose

Defines how the engine handles a request: under which definitions it does so, what the result of a handled request states, which requests the engine does not answer itself, and how handling behaves while documents are imported and while other requests wait.

## Requirements

### Requirement: Handling a request in process
A program SHALL be able to create an engine for a definition store and to hand it a request as a value: a method, a URL, headers, and a body. The engine SHALL give the result of the request as a value. It SHALL open no network connection and no network listener.

#### Scenario: Static scenario answered in process
- **GIVEN** an engine for a store whose definitions hold a static-mode service with the real URL `https://api.example.com/customers/{id}` and one scenario
- **WHEN** the program hands the engine a `GET` request for `https://api.example.com/customers/1`
- **THEN** the result holds a response with that scenario's status code, headers, and body

#### Scenario: Request with only a URL
- **WHEN** the program hands the engine a request that states a URL and nothing else
- **THEN** the request is handled as a `GET` request without headers and without a body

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

### Requirement: Outcome of a handled request
The result of a handled request SHALL state exactly one outcome: a scenario answered as the mode of its service has it, an error scenario answered because no scenario matched, no scenario matched and no error scenario counts, the service forwards its requests, or no service matches. The result SHALL hold a response for the first three outcomes and a URL to forward the request to for the other two, and never both.

#### Scenario: Scenario answered in static mode
- **GIVEN** a static-mode service whose default scenario is `gold`
- **WHEN** a request for the service is handled
- **THEN** the outcome is that a scenario answered, and the result holds a response

#### Scenario: Scenario answered in dynamic mode
- **GIVEN** a dynamic-mode service with a scenario whose text criterion the request contains
- **WHEN** the request is handled
- **THEN** the outcome is that a scenario answered

#### Scenario: Error scenario answered
- **GIVEN** a dynamic-mode service with an error scenario
- **WHEN** a request that matches no scenario is handled
- **THEN** the outcome is that an error scenario answered, and the result holds the response of that scenario

#### Scenario: Error scenario that matches the request
- **GIVEN** a dynamic-mode service whose error scenario has a text criterion that the request contains
- **WHEN** the request is handled
- **THEN** the outcome is that a scenario answered

#### Scenario: No scenario matched
- **GIVEN** a dynamic-mode service with no error scenario, and no universal error scenario
- **WHEN** a request that matches no scenario is handled
- **THEN** the outcome is that no scenario matched, and the result holds the built-in response with status 404

### Requirement: What the result names
The result SHALL state the target of the request after twisting. Where a service was selected, it SHALL name that service and the mode in which the service was handled. Where a scenario gave the response, it SHALL name that scenario.

#### Scenario: Scenario of a static-mode service
- **GIVEN** a static-mode service `Customers` with the real URL `https://api.example.com/customers/{id}` whose default scenario is `gold`
- **WHEN** a request for `https://api.example.com/customers/7?expand=orders` is handled
- **THEN** the result states the target `https://api.example.com/customers/7`, the service `Customers`, the static mode, and the scenario `gold`

#### Scenario: Universal error scenario of another service
- **GIVEN** a dynamic-mode service `Orders` without an error scenario, and the universal error scenario `error` of the service `Customers`
- **WHEN** a request for `Orders` that matches no scenario is handled
- **THEN** the result names the service `Orders`, the dynamic mode, and the scenario `error`

#### Scenario: Built-in response
- **GIVEN** a dynamic-mode service `Orders` with no error scenario, and no universal error scenario
- **WHEN** a request for `Orders` that matches no scenario is handled
- **THEN** the result names the service `Orders` and the dynamic mode, and it names no scenario

#### Scenario: Twisted target
- **GIVEN** an enabled twist configuration with the pair `qa1` to `qa2`
- **WHEN** a request for `http://qa1.example.com/orders` is handled
- **THEN** the result states the target `http://qa2.example.com/orders`

### Requirement: Explanation of a result without a scenario
A result that names no scenario SHALL carry an explanation in words, which says why the engine answered itself or why it did not answer. The explanation of the built-in response SHALL be the text of the body of that response. The explanation for a request that no service matches SHALL name the target after twisting. A result that names a scenario SHALL carry no explanation.

#### Scenario: Built-in response
- **GIVEN** a dynamic-mode service `Orders` with no error scenario, and no universal error scenario
- **WHEN** a request for `Orders` that matches no scenario is handled
- **THEN** the explanation names the service `Orders`, and it is the text of the response body

#### Scenario: No service matches
- **GIVEN** no service matches `https://api.example.com/v1/customers`
- **WHEN** a request for `https://api.example.com/v1/customers` is handled
- **THEN** the explanation says that no service matches the target `https://api.example.com/v1/customers`

#### Scenario: Service in proxy mode
- **GIVEN** a service `Customers` in proxy mode that has a scenario
- **WHEN** a request for `Customers` is handled
- **THEN** the explanation says that the service `Customers` is in proxy mode

#### Scenario: Service without scenarios
- **GIVEN** a service `Customers` in static mode that has no scenario
- **WHEN** a request for `Customers` is handled
- **THEN** the explanation says that the service `Customers` has no scenario

#### Scenario: Scenario answered
- **GIVEN** a static-mode service with a scenario
- **WHEN** a request for the service is handled
- **THEN** the result carries no explanation

### Requirement: Requests that the engine does not answer
The engine SHALL NOT answer a request for a service that is handled in proxy mode, and a request for which no service is selected. The result of such a request SHALL hold no response. It SHALL state the URL to forward the request to, which is the target after twisting, followed by `?` and the query string when the request has one. The engine SHALL give such a result without waiting for a delay.

#### Scenario: Service in proxy mode
- **GIVEN** a proxy-mode service with the real URL `https://api.example.com/customers/{id}` and a scenario
- **WHEN** a `GET` request for `https://api.example.com/customers/7?expand=orders` is handled
- **THEN** the result holds no response, its outcome is that the service forwards its requests, and the URL to forward to is `https://api.example.com/customers/7?expand=orders`

#### Scenario: Service without scenarios
- **GIVEN** a service in static mode with the real URL `https://api.example.com/orders` that has no scenario
- **WHEN** a request for `https://api.example.com/orders` is handled
- **THEN** the result holds no response, its outcome is that the service forwards its requests, and it states the proxy mode

#### Scenario: URL that no service matches
- **GIVEN** no service matches `https://api.example.com/v1/customers`
- **WHEN** a request for `https://api.example.com/v1/customers?active=true` is handled
- **THEN** the result holds no response, its outcome is that no service matches, and the URL to forward to is `https://api.example.com/v1/customers?active=true`

#### Scenario: Twisted target is the URL to forward to
- **GIVEN** an enabled twist configuration with the pair `qa1` to `qa2`, and no service that matches
- **WHEN** a request for `http://qa1.example.com/orders?page=2` is handled
- **THEN** the URL to forward to is `http://qa2.example.com/orders?page=2`

#### Scenario: No delay
- **GIVEN** a proxy-mode service with a delay of 5,000 ms
- **WHEN** a request for the service is handled
- **THEN** the result is given without waiting for the delay

### Requirement: Canceled requests
When the task that handles a request is canceled while the engine waits for a delay, the engine SHALL stop waiting and SHALL give no result: handling SHALL end with a cancellation error.

#### Scenario: Cancellation during a delay
- **GIVEN** a request that waits for a delay of 5,000 ms
- **WHEN** the task that handles the request is canceled
- **THEN** handling ends with a cancellation error, without waiting for the rest of the delay

### Requirement: Handling a request changes no definitions
Handling a request SHALL NOT change the current definitions of the store, and it SHALL NOT save anything to the storage of the store.

#### Scenario: Request for an unknown URL
- **GIVEN** an engine for a store whose storage records what it is given
- **WHEN** a request for a URL that no service matches is handled
- **THEN** the current definitions are as they were before, and the storage has been given nothing
