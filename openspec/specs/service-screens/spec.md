# service-screens Specification

## Purpose

Defines the Services, Service settings, and Scenarios screens: what they show of a service and of its scenarios, how services are searched, how a response mode, a delay, and a default scenario are picked for a service, and how picked settings are marked.

## Requirements

### Requirement: The Services screen lists the services
The Services screen SHALL list every service of the current definitions, in the order of the definitions. For each service it SHALL show the name, the mock URL pattern, and the mode in which the service is handled, as the scenario-responses capability defines that mode. It SHALL show the name of the default scenario for a service that has scenarios, and the delay for a service whose delay is greater than 0.

#### Scenario: Services in the order of the definitions
- **GIVEN** definitions that list the services `Customers`, `Orders`, and `Billing` in that order
- **WHEN** the Services screen is shown
- **THEN** it lists `Customers`, `Orders`, and `Billing` in that order

#### Scenario: Service with a default scenario and a delay
- **GIVEN** the service `Customers` with the mock URL pattern `customer/{id}`, in static mode, with the default scenario `gold` and a delay of 250 ms
- **WHEN** the Services screen is shown
- **THEN** the row of `Customers` shows `customer/{id}`, the static mode, `gold`, and 250 ms

#### Scenario: Service without scenarios
- **GIVEN** the service `Orders` in static mode, which has no scenario and a delay of 0
- **WHEN** the Services screen is shown
- **THEN** the row of `Orders` shows the proxy mode, no default scenario, and no delay

### Requirement: A service with picks is marked
The Services screen SHALL mark every service for which at least one setting is picked, and it SHALL mark no other service.

#### Scenario: One service has a pick
- **GIVEN** a delay of 500 ms was picked for `Orders`, and nothing was picked for `Customers`
- **WHEN** the Services screen is shown
- **THEN** `Orders` is marked as picked, and `Customers` is not

#### Scenario: The picks were taken back
- **GIVEN** a delay of 500 ms was picked for `Orders`
- **WHEN** the picks are reset on the Reset picks screen, and the Services screen is shown
- **THEN** no service is marked as picked

### Requirement: Searching the services
The person SHALL be able to enter a search text on the Services screen. The screen SHALL then list the services whose name, mock URL pattern, real URLs, or tags contain the text, without regard to letter case and to the whitespace around the text. A blank search text SHALL list every service. When no service matches, the screen SHALL say so.

#### Scenario: Search by name
- **GIVEN** the services `Customers` and `Orders`
- **WHEN** the person enters ` CUST `
- **THEN** the screen lists `Customers` and not `Orders`

#### Scenario: Search by URL
- **GIVEN** the service `Customers` with the real URL `http://qa1.example.com/customers/{id}`, and the service `Orders` with the mock URL pattern `http://api.example.com/orders`
- **WHEN** the person enters `qa1`
- **THEN** the screen lists `Customers` and not `Orders`

#### Scenario: Search by tag
- **GIVEN** the service `Customers` with the tag `crm`, and the service `Orders` without tags
- **WHEN** the person enters `crm`
- **THEN** the screen lists `Customers` and not `Orders`

#### Scenario: Nothing matches
- **GIVEN** the services `Customers` and `Orders`
- **WHEN** the person enters `billing`
- **THEN** the screen lists no service, and it says that no service matches `billing`

#### Scenario: Search text is cleared
- **GIVEN** the person entered `cust`, and the screen lists `Customers` only
- **WHEN** the person clears the search text
- **THEN** the screen lists every service

### Requirement: No services
When the current definitions hold no service, the Services screen SHALL say so, and it SHALL say that services come with a definitions document that the app imports.

#### Scenario: Empty definitions
- **GIVEN** a store whose current definitions are empty
- **WHEN** the Services screen is shown
- **THEN** it says that there are no services, and that they come with a definitions document

### Requirement: The Service settings screen shows one service
The Service settings screen SHALL show the name of its service, the description, the mock URL pattern, the real URLs with a mark on the default one, and the tags. It SHALL leave out what the service does not have. It SHALL show the three settings that can be picked, each as the current definitions state it: the response mode, the default scenario, and the delay.

#### Scenario: Service with everything
- **GIVEN** the service `Customers` with the description `Customer directory`, the mock URL pattern `customer/{id}`, two real URLs of which the second is the default, the tag `crm`, the dynamic mode, the default scenario `gold`, and a delay of 100 ms
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** it shows all of them, and it marks the second real URL as the default

#### Scenario: Service with a name and a mock URL pattern only
- **GIVEN** the service `Orders` without a description, real URLs, and tags
- **WHEN** the Service settings screen of `Orders` is shown
- **THEN** it shows the name, the mock URL pattern, and the three settings, and no place for a description, real URLs, or tags

#### Scenario: Service that designates no default scenario
- **GIVEN** the service `Customers` with the scenarios `silver` and `gold` in that order, which designates no default scenario
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** it shows `silver` as the default scenario

### Requirement: The screen says how the service answers
The Service settings screen SHALL say in words how its service answers: in proxy mode that the engine does not answer and that the request is meant for the real service, in static mode that the default scenario answers, and in dynamic mode that the scenario which matches a request best answers. For a service without scenarios it SHALL say that its requests are forwarded in every mode, and it SHALL offer no Scenarios screen.

#### Scenario: Service in static mode
- **GIVEN** the service `Customers` in static mode with the default scenario `gold`
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** it says that the default scenario answers every request

#### Scenario: Service in proxy mode
- **GIVEN** the service `Customers` in proxy mode, which has scenarios
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** it says that the engine does not answer, and that the requests are meant for the real service

#### Scenario: Service without scenarios
- **GIVEN** the service `Orders` in static mode, which has no scenario
- **WHEN** the Service settings screen of `Orders` is shown
- **THEN** it says that the requests for `Orders` are forwarded in every mode because the service has no scenario, and the default scenario opens no screen

### Requirement: Picking a response mode
The Service settings screen SHALL offer the response modes proxy, static, and dynamic, and it SHALL show which one the service has. Choosing a mode SHALL pick that mode for the service, as the service-picks capability defines a pick. The screen SHALL then show the service as it is after the pick.

#### Scenario: A mode is chosen
- **GIVEN** the service `Customers` in proxy mode with the default scenario `silver` and a delay of 250 ms
- **WHEN** the person chooses the static mode on the Service settings screen of `Customers`
- **THEN** the static mode is picked for `Customers`, and the screen shows the static mode, the default scenario `silver`, and a delay of 250 ms

#### Scenario: The mode that the service has
- **GIVEN** the service `Customers` in dynamic mode
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** of the three modes, the dynamic mode is shown as the one that the service has

### Requirement: Picking a delay
The Service settings screen SHALL let the person set the delay of a response in whole milliseconds from 0 to 60,000. When the person has stopped changing the value, the screen SHALL pick that delay for the service, as the service-picks capability defines a pick. It SHALL make one pick for a value that the person reached in several steps, and no pick for the value that the service already has.

#### Scenario: A delay is set
- **GIVEN** the service `Customers` in static mode with the default scenario `silver` and a delay of 250 ms
- **WHEN** the person sets the delay to 500 ms
- **THEN** a delay of 500 ms is picked for `Customers`, and the screen shows the static mode, the default scenario `silver`, and a delay of 500 ms

#### Scenario: A value that is reached in several steps
- **GIVEN** the service `Customers` with a delay of 0
- **WHEN** the person raises the delay to 300 ms in three steps without a pause
- **THEN** one pick is made, which is a delay of 300 ms

#### Scenario: A value above the range
- **GIVEN** the service `Customers` with a delay of 250 ms
- **WHEN** the person enters a delay of 70,000 ms
- **THEN** the screen shows 60,000 ms, and a delay of 60,000 ms is picked

#### Scenario: The value that the service has
- **GIVEN** the service `Customers` with a delay of 250 ms, for which nothing is picked
- **WHEN** the person changes the delay to 300 ms and back to 250 ms without a pause
- **THEN** no pick is made

#### Scenario: A delay of the definitions above the range
- **GIVEN** a document that states a delay of 120,000 ms for `Customers`
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** it shows 120,000 ms, and no pick is made until the person changes the value

### Requirement: Picked settings are marked on the Service settings screen
The Service settings screen SHALL mark each of the three settings that is picked for its service, and no other setting.

#### Scenario: One setting is picked
- **GIVEN** a delay of 500 ms was picked for `Customers`, and nothing else
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** the delay is marked as picked, and the response mode and the default scenario are not

#### Scenario: A plan was picked
- **GIVEN** a plan was picked whose item for `Customers` has the scenario name `silver`, the mode dynamic, and a delay of 70 ms
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** the response mode, the default scenario, and the delay are marked as picked

### Requirement: A picked setting that a plan changed
A plan that is applied changes a picked setting without changing the pick, as the service-picks capability defines it. Where the picked value of a setting differs from the value that the current definitions state, the Service settings screen SHALL show the value of the current definitions, and it SHALL say which value was picked and that a plan changed the setting since.

#### Scenario: A plan was applied over a picked delay
- **GIVEN** a delay of 500 ms was picked for `Customers`, and a plan was applied afterwards whose item for `Customers` has a delay of 0
- **WHEN** the Service settings screen of `Customers` is shown
- **THEN** it shows a delay of 0, it marks the delay as picked, and it says that 500 ms was picked and that a plan changed the delay since

#### Scenario: The setting is picked again
- **GIVEN** a delay of 500 ms was picked for `Customers`, and a plan was applied afterwards whose item for `Customers` has a delay of 0
- **WHEN** the person sets the delay to 300 ms
- **THEN** the screen shows a delay of 300 ms that is marked as picked, and it says nothing about a plan

### Requirement: The Scenarios screen lists the scenarios of one service
The Scenarios screen SHALL list every scenario of its service, in the order of the service. For each scenario it SHALL show the name, the status code, and what a request must contain for the scenario to answer in dynamic mode: the text of a text criterion, that a rule set decides, or that the scenario has no criterion. It SHALL show the method restriction of a scenario that has one, and the delay of a scenario whose delay is greater than 0.

#### Scenario: Scenario with a text criterion
- **GIVEN** the scenario `gold customer` with the status code 201, the text criterion `ABC123`, the method restriction `POST`, and a delay of 500 ms
- **WHEN** the Scenarios screen of its service is shown
- **THEN** the row of `gold customer` shows 201, `ABC123`, `POST`, and 500 ms

#### Scenario: Scenario with a rule set
- **GIVEN** the scenario `by rules`, whose match criterion is a rule set
- **WHEN** the Scenarios screen of its service is shown
- **THEN** the row of `by rules` says that a rule set decides, and it does not show the text of the rule set

#### Scenario: Scenario without a criterion
- **GIVEN** the scenario `error` with the status code 200, no match criterion, no method restriction, and a delay of 0
- **WHEN** the Scenarios screen of its service is shown
- **THEN** the row of `error` shows 200 and says that the scenario has no criterion, and it shows no method and no delay

#### Scenario: Service that lost its scenarios
- **GIVEN** the Scenarios screen of `Customers` is shown, and the app imported a document in which `Customers` has no scenario
- **WHEN** the screens read the store again
- **THEN** the Scenarios screen says that `Customers` has no scenario

### Requirement: The default scenario and the error scenario are marked
The Scenarios screen SHALL mark the default scenario of its service, as the scenario-responses capability defines it, and it SHALL mark no other scenario as the default scenario. It SHALL mark the error scenario of the service when the designation of that scenario counts, as the same capability defines it.

#### Scenario: Designated default scenario
- **GIVEN** the service `Customers` with the scenarios `silver` and `gold` in that order, which designates `gold` as its default scenario
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** `gold` is marked as the default scenario, and `silver` is not

#### Scenario: No designation
- **GIVEN** the service `Customers` with the scenarios `silver` and `gold` in that order, which designates no default scenario
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** `silver` is marked as the default scenario

#### Scenario: Error scenario
- **GIVEN** the service `Customers`, which designates its scenario `error` as its error scenario
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** `error` is marked as the error scenario

#### Scenario: Error designation that names no scenario of the service
- **GIVEN** the service `Customers`, which designates a scenario of the service `Orders` as its error scenario
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** no scenario is marked as the error scenario

### Requirement: Picking the default scenario
Choosing a scenario on the Scenarios screen SHALL pick it as the default scenario of the service, as the service-picks capability defines a pick. The screen SHALL then mark that scenario as the default scenario, and it SHALL stay shown. Choosing SHALL NOT change the response mode of the service. Choosing the scenario that already is the default scenario SHALL pick it as well.

#### Scenario: Another scenario is chosen
- **GIVEN** the service `Customers` in static mode with the default scenario `silver`, which has the scenario `gold`
- **WHEN** the person chooses `gold` on the Scenarios screen of `Customers`
- **THEN** `gold` is picked as the default scenario of `Customers`, the screen marks `gold` as the default scenario and `silver` not, and `Customers` is still in static mode

#### Scenario: The default scenario is chosen
- **GIVEN** the service `Customers` with the default scenario `silver`, for which nothing is picked
- **WHEN** the person chooses `silver`
- **THEN** `silver` is picked as the default scenario of `Customers`, and the screen marks it as picked

#### Scenario: Service in another mode
- **GIVEN** the service `Customers` in dynamic mode
- **WHEN** the person chooses `gold` on the Scenarios screen of `Customers`
- **THEN** `gold` is picked as the default scenario, and `Customers` is still in dynamic mode

### Requirement: The Scenarios screen says when the default scenario answers
For a service that is not handled in static mode, the Scenarios screen SHALL say that the default scenario answers in static mode, and it SHALL name the mode in which the service is handled. For a service in static mode it SHALL say nothing of that kind.

#### Scenario: Service in dynamic mode
- **GIVEN** the service `Customers` in dynamic mode
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** it says that the default scenario answers in static mode, and that `Customers` is in dynamic mode

#### Scenario: Service in static mode
- **GIVEN** the service `Customers` in static mode
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** it says nothing about the mode

### Requirement: The picked default scenario is marked
The Scenarios screen SHALL mark the scenario that is picked as the default scenario of its service as picked. That SHALL hold also when a plan that was applied since made another scenario the default scenario: the screen SHALL then mark that other scenario as the default scenario, and the picked one as picked.

#### Scenario: Picked default scenario
- **GIVEN** `gold` was picked as the default scenario of `Customers`
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** `gold` is marked as the default scenario and as picked

#### Scenario: A plan was applied over the pick
- **GIVEN** `gold` was picked as the default scenario of `Customers`, and a plan was applied afterwards whose item for `Customers` has the scenario name `silver`
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** `silver` is marked as the default scenario, and `gold` is marked as picked

#### Scenario: Nothing is picked
- **GIVEN** nothing was picked for `Customers`
- **WHEN** the Scenarios screen of `Customers` is shown
- **THEN** no scenario is marked as picked

### Requirement: Definitions that share an identifier
A document can give one identifier to several services, and to several scenarios of one service. The Services screen SHALL list each of several services with one identifier, and it SHALL open the Service settings screen for the first of them only. The Scenarios screen SHALL list each of several scenarios with one identifier, and it SHALL let the person choose the first of them only. Each screen SHALL say of the others that an earlier one has their identifier.

#### Scenario: Two services with one identifier
- **GIVEN** definitions in which the services `Customers` and `Customers copy` have the identifier `svc-customers`, in that order
- **WHEN** the Services screen is shown
- **THEN** it lists both, `Customers` opens its Service settings screen, and `Customers copy` opens none and says that an earlier service has its identifier

#### Scenario: Two scenarios with one identifier
- **GIVEN** a service whose scenarios `gold` and `gold copy` have the identifier `scn-gold`, in that order
- **WHEN** the Scenarios screen of that service is shown
- **THEN** it lists both, `gold` can be chosen, and `gold copy` cannot be chosen and says that an earlier scenario has its identifier
