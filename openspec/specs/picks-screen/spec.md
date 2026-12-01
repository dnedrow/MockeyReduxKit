# picks-screen Specification

## Purpose

Defines the Reset picks screen and the Picks tab: what the screen lists as picked, how the tab counts the services that have picks, and how all picks are taken back after the person confirmed it.

## Requirements

### Requirement: The Reset picks screen lists what is picked
The Reset picks screen SHALL list every service of the current definitions that has a pick, in the order of the definitions. For each of them it SHALL show the name of the service, and every setting that is picked for it with the picked value: the default scenario by the name of the scenario, the response mode, and the delay. It SHALL NOT show a setting that was not picked, and no service without a pick.

#### Scenario: Picks for two services
- **GIVEN** definitions that list `Customers` before `Orders`, a delay of 500 ms was picked for `Orders`, and `gold` was picked as the default scenario of `Customers` afterwards
- **WHEN** the Reset picks screen is shown
- **THEN** it lists `Customers` with the default scenario `gold`, and then `Orders` with a delay of 500 ms, and nothing else

#### Scenario: A plan was picked
- **GIVEN** a plan was picked whose item for `Customers` has the scenario name `silver`, the mode dynamic, and a delay of 70 ms
- **WHEN** the Reset picks screen is shown
- **THEN** it lists `Customers` with the default scenario `silver`, the dynamic mode, and a delay of 70 ms

#### Scenario: A plan was applied
- **GIVEN** nothing was picked, and a plan was applied that changed `Customers`
- **WHEN** the Reset picks screen is shown
- **THEN** it lists no service

### Requirement: A picked value that a plan changed
Where the picked value of a setting differs from the value that the current definitions state, because a plan was applied after the pick, the Reset picks screen SHALL show the picked value, and it SHALL say that a plan changed the setting since.

#### Scenario: A plan was applied over a picked delay
- **GIVEN** a delay of 500 ms was picked for `Customers`, and a plan was applied afterwards whose item for `Customers` has a delay of 0
- **WHEN** the Reset picks screen is shown
- **THEN** it lists `Customers` with a delay of 500 ms, and it says that a plan changed the delay since

#### Scenario: No plan was applied since
- **GIVEN** a delay of 500 ms was picked for `Customers`, and no plan was applied afterwards
- **WHEN** the Reset picks screen is shown
- **THEN** it lists `Customers` with a delay of 500 ms, and it says nothing about a plan

### Requirement: The Picks tab counts the services with picks
The Picks tab SHALL show the number of services that have a pick, whichever tab is selected. It SHALL show no number when nothing is picked.

#### Scenario: Two services have picks
- **GIVEN** settings were picked for `Customers` and for `Orders`
- **WHEN** the Services tab is selected
- **THEN** the Picks tab shows the number 2

#### Scenario: Nothing is picked
- **GIVEN** nothing is picked
- **WHEN** the view is shown
- **THEN** the Picks tab shows no number

#### Scenario: A setting is picked on another tab
- **GIVEN** nothing is picked, and the Services tab shows the Service settings screen of `Customers`
- **WHEN** the person chooses the static mode
- **THEN** the Picks tab shows the number 1

### Requirement: Taking all picks back
The Reset picks screen SHALL offer to reset the picks when at least one setting is picked, and it SHALL NOT offer it when nothing is picked. It SHALL ask the person to confirm the reset. When the person confirms, the screen SHALL take all picks back, as the service-picks capability defines it. When the person cancels, nothing SHALL change.

#### Scenario: Reset is confirmed
- **GIVEN** a document was imported in which `Customers` has the default scenario `gold` and `Orders` a delay of 0, and afterwards `silver` was picked as the default scenario of `Customers` and a delay of 500 ms for `Orders`
- **WHEN** the person chooses the reset on the Reset picks screen and confirms it
- **THEN** nothing is picked, the screen says that nothing is picked, and the Services screen shows `Customers` with the default scenario `gold` and `Orders` without a delay

#### Scenario: Reset is canceled
- **GIVEN** a delay of 500 ms was picked for `Orders`
- **WHEN** the person chooses the reset and cancels the confirmation
- **THEN** the Reset picks screen still lists `Orders` with a delay of 500 ms, and `Orders` still has that delay

#### Scenario: Nothing is picked
- **GIVEN** nothing is picked
- **WHEN** the Reset picks screen is shown
- **THEN** the reset cannot be chosen

#### Scenario: A plan that was applied stays
- **GIVEN** a plan was applied that put `Customers` into proxy mode, and the static mode was picked for `Orders` afterwards
- **WHEN** the person confirms the reset
- **THEN** the Services screen shows `Customers` in proxy mode, and `Orders` in the mode that it had before its pick

### Requirement: The screen says what a reset does
The Reset picks screen SHALL say that picks are remembered until they are reset or a document is imported, that a reset takes all of them back, and that what a plan which was applied gave to services stays. The confirmation SHALL say that the reset cannot be undone.

#### Scenario: Screen with picks
- **GIVEN** a delay of 500 ms was picked for `Orders`
- **WHEN** the Reset picks screen is shown
- **THEN** it says how long picks are remembered, that a reset takes all of them back, and that the settings of an applied plan stay

#### Scenario: Confirmation
- **GIVEN** a delay of 500 ms was picked for `Orders`
- **WHEN** the person chooses the reset
- **THEN** the confirmation says that the reset cannot be undone

### Requirement: Nothing is picked
When nothing is picked, the Reset picks screen SHALL say so, and it SHALL say that settings which are picked on the Services tab and plans which are picked on the Plans tab are listed on this screen.

#### Scenario: No picks
- **GIVEN** nothing is picked
- **WHEN** the Reset picks screen is shown
- **THEN** it says that nothing is picked, and where picks are made
