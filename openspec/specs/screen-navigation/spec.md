# screen-navigation Specification

## Purpose

Defines the view that an app shows for a definition store: its three tabs and the navigation stack of each, which screen leads to which, what becomes of a screen whose service is gone, when the screens read the store again, how a failure is shown, and how the view is closed.

## Requirements

### Requirement: A view for a definition store
The package SHALL offer one view that an app creates for a definition store and shows on an iPhone or an iPad. The view SHALL show the current definitions and the picks of that store. It SHALL change the store only by picking a setting of a service, by applying or picking a plan, and by taking the picks back. It SHALL NOT import a document, and showing the view SHALL change nothing.

#### Scenario: Store with definitions
- **GIVEN** a store whose current definitions hold the services `Customers` and `Orders`
- **WHEN** an app shows the view for that store
- **THEN** the Services screen lists `Customers` and `Orders`

#### Scenario: Store without definitions
- **GIVEN** a store whose current definitions are empty
- **WHEN** an app shows the view for that store
- **THEN** the Services screen says that there are no services, the Plans screen says that there are no plans, and the Reset picks screen says that nothing is picked

#### Scenario: Showing the view changes nothing
- **GIVEN** a store with storage that records what it is given
- **WHEN** an app shows the view for that store, and a person visits every tab
- **THEN** the current definitions and the picks are as they were before, and the storage has been given nothing

### Requirement: Three tabs, one for each flow of screens
The view SHALL show three tabs in this order: Services, Plans, and Picks. The Services tab SHALL be selected when the view is first shown. The Services screen SHALL be the first screen of the Services tab, the Plans screen the first screen of the Plans tab, and the Reset picks screen the first screen of the Picks tab.

#### Scenario: The view is first shown
- **WHEN** an app shows the view
- **THEN** the tabs are Services, Plans, and Picks in that order, the Services tab is selected, and it shows the Services screen

#### Scenario: Another tab is selected
- **WHEN** the person selects the Plans tab, and then the Picks tab
- **THEN** the Plans tab shows the Plans screen, and the Picks tab shows the Reset picks screen

#### Scenario: The view on an iPad
- **WHEN** an app shows the view on an iPad
- **THEN** it shows the same three tabs, and each tab starts with the same screen as on an iPhone

### Requirement: Each tab keeps a navigation stack of its own
Each tab SHALL have a navigation stack of its own. A screen that is opened on a tab SHALL be pushed onto the stack of that tab, and the person SHALL be able to go back to the screen before it. Selecting another tab SHALL leave the stack of every tab as it is.

#### Scenario: A tab is left and selected again
- **GIVEN** the Services tab shows the Service settings screen of `Customers`
- **WHEN** the person selects the Plans tab, and then the Services tab again
- **THEN** the Services tab shows the Service settings screen of `Customers`

#### Scenario: Going back
- **GIVEN** the Services tab shows the Scenarios screen of `Customers`, which was opened from the Service settings screen of `Customers`
- **WHEN** the person goes back twice
- **THEN** the tab shows the Service settings screen of `Customers` after the first step, and the Services screen after the second

### Requirement: Which screen leads to which
A service on the Services screen SHALL open the Service settings screen of that service. The default scenario on the Service settings screen SHALL open the Scenarios screen of that service. A service on the Reset picks screen SHALL open the Service settings screen of that service on the stack of the Picks tab. A screen SHALL show and do the same on whichever tab it was opened.

#### Scenario: From a service to its scenarios
- **GIVEN** the Services screen lists `Customers`, which has scenarios
- **WHEN** the person chooses `Customers`, and then the default scenario on the Service settings screen
- **THEN** the Services tab shows the Scenarios screen of `Customers`

#### Scenario: From a pick to its service
- **GIVEN** a delay was picked for `Orders`, and the Services tab shows the Services screen
- **WHEN** the person selects the Picks tab, and chooses `Orders` on the Reset picks screen
- **THEN** the Picks tab shows the Service settings screen of `Orders`, and the Services tab still shows the Services screen

#### Scenario: The same screen on another tab
- **GIVEN** the Picks tab shows the Service settings screen of `Orders`
- **WHEN** the person chooses the static mode on that screen
- **THEN** the static mode is picked for `Orders`, as it is when the screen was opened on the Services tab

### Requirement: A screen whose service is gone
When the screens read the store again and the current definitions hold no service with the identifier of the service that a pushed screen shows, the stack SHALL drop that screen and every screen above it. Every screen below it SHALL stay, and so SHALL the stacks of the other tabs. A screen whose service the current definitions still hold SHALL show that service as they state it.

#### Scenario: Service that an import removed
- **GIVEN** the Services tab shows the Scenarios screen of `Customers` above the Service settings screen of `Customers`
- **WHEN** the app imports a document that holds no service with the identifier of `Customers`, and the screens read the store again
- **THEN** the Services tab shows the Services screen, which lists the services of the imported document

#### Scenario: Stack of another tab
- **GIVEN** the Services tab shows the Service settings screen of `Customers`, and the Picks tab shows the Service settings screen of `Orders`
- **WHEN** the app imports a document that holds `Customers` and no service with the identifier of `Orders`, and the screens read the store again
- **THEN** the Picks tab shows the Reset picks screen, and the Services tab still shows the Service settings screen of `Customers`

#### Scenario: Service that an import changed
- **GIVEN** the Services tab shows the Service settings screen of `Customers`, which has a delay of 100 ms
- **WHEN** the app imports a document in which the service with the identifier of `Customers` has a delay of 250 ms, and the screens read the store again
- **THEN** the screen stays, and it shows a delay of 250 ms

### Requirement: When the screens read the store
The screens SHALL show the definitions and the picks as they were when the screens last read the store. They SHALL read the store when the view appears, when a tab is selected, when the app becomes active again, when the person pulls down on a list, and after every pick, plan, and reset that the screens make. A change that the app makes to the store SHALL show after the next of those reads, and not before.

#### Scenario: Change that a screen makes
- **GIVEN** the Service settings screen of `Customers` shows the proxy mode
- **WHEN** the person chooses the static mode, and goes back to the Services screen
- **THEN** the Services screen shows `Customers` in static mode

#### Scenario: Change that the app makes
- **GIVEN** the Services screen shows `Customers` in static mode
- **WHEN** the app applies a plan in code that puts `Customers` into proxy mode
- **THEN** the Services screen still shows `Customers` in static mode

#### Scenario: Pulling down on a list
- **GIVEN** the app applied a plan that put `Customers` into proxy mode after the screens last read the store
- **WHEN** the person pulls down on the list of the Services screen
- **THEN** the Services screen shows `Customers` in proxy mode

#### Scenario: A tab is selected
- **GIVEN** the app applied a plan that put `Customers` into proxy mode after the screens last read the store
- **WHEN** the person selects the Plans tab, and then the Services tab
- **THEN** the Services screen shows `Customers` in proxy mode

#### Scenario: The app becomes active again
- **GIVEN** the view is shown, the app is in the background, and the definitions of the store changed since the screens last read the store
- **WHEN** the app becomes active again
- **THEN** the screens show the definitions and the picks that the store holds at that time

### Requirement: A failure is shown, and the screens show what the store holds
When a pick, a plan, or a reset fails, the view SHALL show the explanation of the failure to the person, and the screens SHALL read the store again. They SHALL then show the settings that the store holds, and not the ones that the person chose.

#### Scenario: Pick that cannot be saved
- **GIVEN** a store whose storage can store no picks, and the Service settings screen of `Customers` shows a delay of 250 ms
- **WHEN** the person sets the delay to 500 ms
- **THEN** the view shows the explanation of the storage, and the screen shows a delay of 250 ms again

#### Scenario: Service that is gone
- **GIVEN** the Service settings screen of `Customers` is shown, and the app imported a document without that service after the screens last read the store
- **WHEN** the person chooses the static mode
- **THEN** the view says that no service has the identifier, and the Services tab shows the Services screen with the services of the imported document

#### Scenario: Plan that is gone
- **GIVEN** the Plans screen lists `Error path`, and the app imported a document without that plan after the screens last read the store
- **WHEN** the person applies `Error path`
- **THEN** the view says that no plan has the identifier, and the Plans screen lists the plans of the imported document

#### Scenario: Reset that cannot be saved
- **GIVEN** a delay of 500 ms was picked for `Customers`, and the storage can store nothing anymore
- **WHEN** the person confirms the reset on the Reset picks screen
- **THEN** the view shows the explanation of the storage, and the Reset picks screen still lists `Customers` with a delay of 500 ms

### Requirement: Closing the view
When the app presents the view over its own content, such as in a sheet, the first screen of every tab SHALL offer a Done action that closes the view. A screen that was pushed SHALL offer the way back and no Done action. When the app shows the view as a part of its own content, the view SHALL offer no Done action.

#### Scenario: View in a sheet
- **GIVEN** the app presents the view in a sheet
- **WHEN** the person chooses Done on the first screen of any tab
- **THEN** the sheet is closed

#### Scenario: Pushed screen
- **GIVEN** the app presents the view in a sheet
- **WHEN** the person opens the Service settings screen of `Customers`
- **THEN** that screen offers the way back to the Services screen and no Done action

#### Scenario: View as a part of the app
- **WHEN** the app shows the view as the content of one of its own tabs
- **THEN** no screen offers a Done action
