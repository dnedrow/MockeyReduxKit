# plans-screen Specification

## Purpose

Defines the Plans screen: what it shows of a plan and of its items, how a plan is applied or picked from the screen, and how the screen shows what the report of the plan says.

## Requirements

### Requirement: The Plans screen lists the plans
The Plans screen SHALL list every plan of the current definitions, in the order of the definitions. For each plan it SHALL show the name, the description when the plan has one, the tags, and the number of its items. It SHALL mark the default plan, as the service-plans capability defines it, and no other plan.

#### Scenario: Plans in the order of the definitions
- **GIVEN** definitions that list the plans `Gold path` and `Error path` in that order
- **WHEN** the Plans screen is shown
- **THEN** it lists `Gold path` and `Error path` in that order

#### Scenario: Plan with a description and tags
- **GIVEN** the plan `Gold path` with the description `Everything gold`, the tag `demo`, and two items
- **WHEN** the Plans screen is shown
- **THEN** the row of `Gold path` shows `Everything gold`, `demo`, and that the plan has two items

#### Scenario: Default plan
- **GIVEN** definitions with the plans `Gold path` and `Error path`, whose settings designate `Gold path` as the default plan
- **WHEN** the Plans screen is shown
- **THEN** `Gold path` is marked as the default plan, and `Error path` is not

#### Scenario: Designation that names no plan
- **GIVEN** definitions whose settings designate a default plan that the definitions do not hold
- **WHEN** the Plans screen is shown
- **THEN** no plan is marked as the default plan

### Requirement: The items of a plan
The Plans screen SHALL let the person see the items of each plan, in the order of the plan. For each item it SHALL show the service name, the response mode, the delay, and the scenario name. For an item that states no scenario name it SHALL say that the default scenario of the service stays as it is. For a plan without items it SHALL say that the plan has none.

#### Scenario: Item with a scenario name
- **GIVEN** the plan `Gold path` with an item for `Customers` that has the scenario name `gold customer`, the mode static, and a delay of 250 ms
- **WHEN** the person looks at the items of `Gold path`
- **THEN** the item shows `Customers`, `gold customer`, the static mode, and 250 ms

#### Scenario: Item without a scenario name
- **GIVEN** the plan `Gold path` with an item for `Orders` that has the mode proxy, a delay of 0, and no scenario name
- **WHEN** the person looks at the items of `Gold path`
- **THEN** the item shows `Orders`, the proxy mode, and a delay of 0, and it says that the default scenario stays as it is

#### Scenario: Plan without items
- **GIVEN** a plan without items
- **WHEN** the person looks at its items
- **THEN** the screen says that the plan has no items

### Requirement: Applying a plan
The Plans screen SHALL offer to apply each plan. Applying SHALL apply the plan to the current definitions as the service-plans capability defines it. It SHALL pick nothing, so that the plan is not remembered.

#### Scenario: A plan is applied
- **GIVEN** the service `Customers` in static mode, and the plan `Error path` with an item for `Customers` that has the mode proxy
- **WHEN** the person applies `Error path` on the Plans screen
- **THEN** `Customers` is in proxy mode in the current definitions, nothing is picked, and the Services screen shows `Customers` in proxy mode

### Requirement: Picking a plan
The Plans screen SHALL offer to pick each plan. Picking SHALL pick the plan as the service-picks capability defines it, so that the settings of its items are remembered.

#### Scenario: A plan is picked
- **GIVEN** the service `Customers` with the scenario `silver`, and the plan `Error path` with an item for `Customers` that has the scenario name `silver`, the mode dynamic, and a delay of 70 ms
- **WHEN** the person picks `Error path` on the Plans screen
- **THEN** `Customers` is in dynamic mode with the default scenario `silver` and a delay of 70 ms, and the Reset picks screen lists those three settings for `Customers`

### Requirement: The screen says what applying and picking do
The Plans screen SHALL say what differs between the two: that a plan which is applied is not remembered and lasts until the app ends at the latest, and that a plan which is picked is remembered until the picks are reset or a document is imported.

#### Scenario: Screen with plans
- **GIVEN** definitions with at least one plan
- **WHEN** the Plans screen is shown
- **THEN** it says how long an applied plan lasts, and how long a picked plan is remembered

### Requirement: The outcome of a plan
After a plan was applied or picked on the screen, the screen SHALL say so with that plan, and whether it was applied or picked. It SHALL name the service name of every item that was skipped, and every scenario name that named no scenario together with the name of its service. For a plan of which everything was applied, it SHALL say that every item was applied. It SHALL show the outcome of the plan that was applied or picked last, and of no other.

#### Scenario: Plan that was applied completely
- **GIVEN** a plan whose items all name a service and a scenario of that service
- **WHEN** the person applies the plan
- **THEN** the screen says with that plan that it was applied, and that every item was applied

#### Scenario: Plan with items that could not be applied
- **GIVEN** the plan `Error path` with an item for `Shipping`, which is the name of no service, and an item for `Customers` with the scenario name `platinum`, which `Customers` does not have
- **WHEN** the person picks `Error path`
- **THEN** the screen says with `Error path` that it was picked, that the item for `Shipping` was skipped, and that `platinum` names no scenario of `Customers`

#### Scenario: Another plan afterwards
- **GIVEN** the screen shows the outcome of `Error path`
- **WHEN** the person applies `Gold path`
- **THEN** the screen shows the outcome of `Gold path`, and no outcome with `Error path`

### Requirement: No plans
When the current definitions hold no plan, the Plans screen SHALL say so, and it SHALL say that plans come with a definitions document.

#### Scenario: Definitions without plans
- **GIVEN** definitions that hold services and no plan
- **WHEN** the Plans screen is shown
- **THEN** it says that there are no plans, and that they come with a definitions document

### Requirement: Plans that share an identifier
A document can give one identifier to several plans. The Plans screen SHALL list each of them, and it SHALL offer to apply and to pick the one that the definitions list first only. It SHALL say of every other one that an earlier plan has its identifier.

#### Scenario: Two plans with one identifier
- **GIVEN** definitions in which the plans `Gold path` and `Gold path copy` have the identifier `plan-gold`, in that order
- **WHEN** the Plans screen is shown
- **THEN** it lists both, `Gold path` can be applied and picked, and `Gold path copy` can be neither and says that an earlier plan has its identifier
