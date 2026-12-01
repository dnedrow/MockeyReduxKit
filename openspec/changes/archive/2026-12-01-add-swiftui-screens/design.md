# Design

## Context

See `proposal.md` for the motivation. `MockeyReduxUI` holds one source file, which imports `MockeyReduxLib` and declares nothing. A `DefinitionStore`, which is an actor, holds the current definitions and the picks. A caller reads `definitions`, picks a setting with `pickDefaultScenario(_:for:)`, `pickResponseMode(_:for:)`, or `pickDelay(milliseconds:for:)`, applies or picks a plan, and takes the picks back with `resetPicks()`. The picks themselves are internal, and so are the lookups that say which scenario is the default scenario of a service. The store counts its changes in a revision that is internal as well, and it notifies nobody.

These facts shape the design:

- A Mac builds the package for macOS 12, because the manifest names no platform for macOS. The objects of the current build state `minos 12.0`. `NavigationStack` needs macOS 13, `@Observable` and `ContentUnavailableView` need macOS 14, and the `Tab` API needs macOS 15, so the screens do not compile in that build.
- The package is built with Xcode 27.3. Standard SwiftUI components that are built with the SDK of iOS 26 or later have Liquid Glass on those systems without any code. The glass button styles and `GlassEffectContainer` exist from iOS 26 on only.
- A plan that is applied changes a picked setting without changing the pick. The value that was picked and the value that the current definitions state can therefore differ until the app ends.
- A document can give one identifier to several services, to several scenarios of one service, and to several plans. The readers of this package and of `mockey-kt` refuse no such document, and every lookup by identifier takes the first.
- A text literal that is given to a SwiftUI view is a localization key. SwiftUI looks it up in the main bundle, which is the app and not this package.
- `xcodebuild` builds the package for iOS with the scheme `MockeyReduxKit-Package`, as the `remember-picks` change verified. Simulators with iOS 18.6 and with iOS 27.0 are installed.

Eleven decisions come from the owner of the project:

1. The screens are the Services, Scenarios, Service settings, Plans, and Reset picks screens.
2. They are grouped into three tabs, one for each flow of screens: Services, with Services, Service settings, and Scenarios in that order; Plans; and Picks, with the Reset picks screen.
3. The screens are SwiftUI: a `TabView`, with one `NavigationStack` for each tab.
4. Navigation uses a hashable `Route` enum, one centralized `.navigationDestination`, and an observable router for navigation in code.
5. The screens use standard SwiftUI components.
6. A style system is private to the module, defined in one place, and assigned to the individual components. The design picks its first colors, and the style is explored further later.
7. The texts use the standard system fonts in Dynamic Type text styles.
8. iOS 18 is the platform of the package.
9. The library runs on iOS and iPadOS and on nothing else. No other platform is taken into account.
10. The picks can be read. The store sends no notification of a change.
11. Controls such as buttons are enabled for Liquid Glass.

The proposal left eight points to this design. Where each one is decided:

| Open point of the proposal | Decided by |
|---|---|
| How a Mac keeps building the package | "The package has one platform, and the screens compile for iOS only" |
| How an app closes the view | "`MockeyView` is the public API, and it owns the model and the router" |
| How a delay is entered, and when it is picked | "Service settings is a form whose settings are picked as they change" |
| What the screens show when a plan changed a picked setting | "A picked setting keeps its mark when a plan changed it" |
| Definitions that share an identifier | "A row has an identity that holds when identifiers are shared" |
| How the texts stay English | "The texts are plain strings in one place" |
| Which controls show Liquid Glass, and how they look on iOS 18 | "Liquid Glass comes from the system, and the style holds the one availability check" |
| The first values of the style | "The style is one value with roles" |

## Goals / Non-Goals

**Goals:**

- The screens show what the engine does. No rule about definitions is stated a second time in the module of the screens.
- The store is the only source of truth. The screens keep no setting of their own, and every screen shows the same reading of the store.
- The look, the texts, and the mapping from a route to its screen each have one place.
- What decides something is no view: the router, the model, the search, and the texts can be tested without drawing a screen.
- `swift build` and `swift test` keep working on a Mac, and the lint workflow needs no change.
- What `MockeyReduxLib` gains is readers only. No signature that exists changes, and there is no new package dependency.

**Non-Goals:**

- Following a change that the app makes to the store while the screens are showing. The owner left notifications out, and a later change can add them.
- A style or a tint that an app sets, and more than one style.
- Glass of the module's own: `glassEffect` on a view, and transitions that morph glass.
- A layout for the iPad alone, such as a split view or a sidebar. The tab view and the stacks are the same on both kinds of device.
- Keeping the selected tab and the stacks after the view was closed.
- A router that the app drives, such as a link from the app into one screen.
- Tests that draw a view and compare pictures.
- New API of iOS 18 in the engine. Its sources stay as they are.

## Decisions

How the parts depend on one another:

```
app
 |
 | MockeyView(store:)
 v
+------------------------------------------------------------------------+
| MockeyView                    owns the ScreenModel and the Router      |
|                                                                        |
|  TabView, selection: the selected flow of the router                   |
|  +------------------+   +------------------+   +------------------+    |
|  | Services flow    |   | Plans flow       |   | Picks flow       |    |
|  | NavigationStack  |   | NavigationStack  |   | NavigationStack  |    |
|  | path: [Route]    |   | path: [Route]    |   | path: [Route]    |    |
|  +--------+---------+   +--------+---------+   +--------+---------+    |
|           |                      |                      |              |
|           +----------- one mapping: Route -> screen ----+              |
|                                                                        |
|  Services -> Service settings -> Scenarios      Plans       Reset picks|
+------------------------------------------------------------------------+
      |                         |                           |
      | reads the definitions   | picks, plans, and         | look and words
      | and the picks in one    | the reset                 |
      | step                    |                           v
      v                         v                      Style, Texts
+------------------------------------------------+
| DefinitionStore (actor, MockeyReduxLib)        |
+------------------------------------------------+
```

### The package has one platform, and the screens compile for iOS only

`Package.swift` states `platforms: [.iOS(.v18)]`. That platform covers iPadOS, and it holds for all three library products, because a package has one list of platforms. With iOS 18 as the floor, the `Tab` API, `@Observable`, `NavigationStack`, `ContentUnavailableView`, and `@Entry` need no availability check. The only check in the module is the one for Liquid Glass.

Every source file of `MockeyReduxUI` and of its test target is wrapped in `#if os(iOS)`. A Mac then compiles `MockeyReduxUI` as a module without declarations, so `swift build` and `swift test` work as they do today and cover the engine. The condition names the one platform of the library. It adds no code path for another platform: there is nothing in the `#else`.

The screens are built and tested with `xcodebuild`, which is how the earlier changes built the package for iOS:

```shell
xcodebuild build -scheme "MockeyReduxKit-Package" -destination "generic/platform=iOS Simulator" -skipPackagePluginValidation
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 16,OS=18.6" -only-testing:MockeyReduxUITests -skipPackagePluginValidation
xcodebuild test -scheme "MockeyReduxKit-Package" -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" -only-testing:MockeyReduxUITests -skipPackagePluginValidation
```

The first simulator runs iOS 18, which has no Liquid Glass. The second has Liquid Glass.

*Alternatives:* Naming macOS 15 as a second platform would let `swift test` run the tests of the screens. It would declare a platform on which the library never runs, against decision 9 of the owner, and the API of SwiftUI that exists on iOS only would need conditions all the same. Keeping iOS 15 for the engine and marking the screens as available from iOS 18 would keep older apps on the engine, and it would put an availability attribute on every type of the module. The owner decided on one floor. Building with `xcodebuild` only would lose `swift test`, which runs the tests of the engine in seconds and without a simulator.

### `MockeyView` is the public API, and it owns the model and the router

```swift
public struct MockeyView: View {
    public init(store: DefinitionStore)
    public var body: some View { get }
}
```

The view creates a `ScreenModel` for the store and a `Router`, keeps both as private state, and puts both into the environment by their types. The screens read them from there. An app presents the view itself, in a sheet or in a full-screen cover, or it shows the view as a part of its own content:

```swift
.sheet(isPresented: $showsMockey) {
    MockeyView(store: store)
}
```

The view reads `isPresented` and `dismiss` from the environment, outside of its tab view. When the view is presented, it gives the first screen of every stack a Done button as the confirmation action of the toolbar. A pushed screen has the back button of the stack. A view that is no presentation gets no Done button.

The view cannot be pushed onto a navigation stack of the app. Each of its tabs has a navigation stack with a path of its own, and SwiftUI does not nest such a stack in another one: on iOS 18.6 and on iOS 27.0, a link of the app that has the view as its destination shows nothing. The documentation comment and `README.md` say so. As the content of a tab of the app, the view shows its own tab bar above the one of the app.

The model and the router are state of the view, so a view that is created again at the same place with another store keeps the first store. The documentation comment says so, and it names `id(_:)` as the way to show another store.

*Alternatives:* A public model that the app creates and hands to the view would let the app read what the screens read. It doubles the public API for a need that nobody has yet. A modifier that presents the screens would decide how they are presented, which is the app's decision.

### Three flows are three tabs, and the router holds one path for each

```swift
enum Flow: Hashable, CaseIterable {
    case services, plans, picks
}

enum Route: Hashable {
    case serviceSettings(ServiceID)
    case scenarios(ServiceID)
}

@MainActor @Observable
final class Router {
    var selectedFlow: Flow
    var servicesPath: [Route]
    var plansPath: [Route]
    var picksPath: [Route]

    func show(_ route: Route, in flow: Flow)
    func pop(in flow: Flow)
    func popToRoot(_ flow: Flow)
    func prune(keeping holds: (ServiceID) -> Bool)
}
```

The tab view takes its selection from `selectedFlow` and declares its tabs with the `Tab` API. Each tab holds a `NavigationStack` whose path is the path of its flow in the router. The type is called `Flow` after the flows of screens, and because `Tab` is a type of SwiftUI.

A path is an array of routes and no `NavigationPath`, so the router and its tests can read what a stack shows. Each flow has a stored path of its own, so a push on one tab does not invalidate the stacks of the other two.

A route states the identifier of its service and not the service. A screen looks its service up in the reading of the model, so it shows the service as the store states it now, and the route stays valid when the service changes. `prune(keeping:)` cuts each path at the first route whose service the definitions no longer hold. The view calls it whenever a reading changed what the model holds, which gives the requirement "A screen whose service is gone" of `screen-navigation`. A reading that changed nothing took no service away. A screen of a service can be drawn once more before its stack drops it. It then shows a `ContentUnavailableView` that says that the service is gone, and no setting.

A screen opens the next one with a `NavigationLink` that carries a route. The functions of the router are for navigation in code: `prune(keeping:)` is the first such use, and `show(_:in:)`, `pop(in:)`, and `popToRoot(_:)` select a tab and change its stack without a tap.

*Alternatives:* `NavigationPath` erases the type of its elements, so a path could not be pruned or tested by its routes. One router for each tab would make three objects of what is one state, and a step from one tab to another would need a fourth object. A route that carries the service as a value shows a value that is out of date after the next reading.

### One place maps a route to its screen

```swift
extension View {
    func routeDestinations() -> some View {
        leftToRightContent()
            .navigationDestination(for: Route.self) { route in
                Group {
                    switch route {
                    case .serviceSettings(let id): ServiceSettingsScreen(serviceID: id)
                    case .scenarios(let id): ScenariosScreen(serviceID: id)
                    }
                }
                .leftToRightContent()
            }
    }
}
```

The first screen of each of the three stacks gets this modifier. SwiftUI asks for the destinations of each stack, and the mapping itself exists once. Every stack can therefore show every route, which is how the Picks tab opens the Service settings screen of a service.

Every screen passes through this modifier, as the first screen of a stack or as the screen of a route. It is therefore also the one place that gives the content of a screen its layout direction, which "The texts are plain strings in one place" explains.

*Alternatives:* A destination beside each link spreads the mapping over the screens, and a route that is pushed in code would find no destination on a stack whose screens do not declare it.

### One model holds a reading of the store, and every screen reads it

```swift
@MainActor @Observable
final class ScreenModel {
    private(set) var definitions: Definitions
    private(set) var picks: Picks
    private(set) var planOutcome: PlanOutcome?
    var failure: Failure?

    func refresh() async
    func pickResponseMode(_ mode: ResponseMode, for service: ServiceID) async -> Bool
    func pickDelay(milliseconds: Int, for service: ServiceID) async -> Bool
    func pickDefaultScenario(_ scenario: ScenarioID, for service: ServiceID) async -> Bool
    func applyPlan(_ plan: PlanID) async
    func pickPlan(_ plan: PlanID) async
    func resetPicks() async
}
```

`refresh()` reads the definitions and the picks in one step. An extension of `DefinitionStore` in `MockeyReduxUI` declares a function that is isolated to the actor and returns both, so the two belong together and the engine needs no API for it. Until its first reading, the model says that it has read nothing, so a screen states no empty state for a store that it has not read yet. A reading that states what the model shows already changes nothing, so no screen is drawn again for it.

Every function that changes something calls the store, and it reads the store again afterwards, whether the call succeeded or failed. A failure sets `failure` to the explanation of the error, which every error of the engine has as its `localizedDescription`. The model sets it after that reading and not before: the reading is what drops the screens of a service that is gone, and a navigation stack loses a change to its path that arrives while an alert is on its way in. With the failure after the reading, the two reach the view in one step. The screens then show what the store holds, which is the requirement "A failure is shown, and the screens show what the store holds". The three functions that pick a setting return whether the pick was made.

The model derives the rows of the lists once for each reading and not in a `body`: the rows of the services, of the scenarios of a service, of the plans, and of the picks. A row states what the screen shows and what the search looks at.

`planOutcome` is the report of the plan that was applied or picked last on the Plans screen, with the identifier of the plan and with whether it was applied or picked. The model drops the outcome when a reading no longer holds that plan as it was applied, so an outcome is never shown with another plan that an import gave the same identifier.

The tests of the model use a `DefinitionStore` with in-memory storage, and custom storage that fails for the failures. The model has no protocol in front of the store.

*Alternatives:* A model for each screen would read the store once for each screen, and two screens could show two readings. A protocol over the store would exist for the tests alone, and the store is cheap to create.

### When the screens read the store

| The model reads the store | Where |
|---|---|
| The view appears | `task` of `MockeyView` |
| A tab is selected | `onChange` of the selected flow |
| The app becomes active again | `onChange` of the scene phase |
| The person pulls down on a list | `refreshable` of each list |
| After a pick, a plan, and a reset of the screens | The functions of the model |

After each reading that changed what the model holds, the view prunes the paths of the router. The store sends no notification, by decision 10 of the owner, so a change that the app makes while a screen is showing appears at the next reading.

*Alternatives:* Asking the store for its revision at short intervals would show such a change within a second, with a timer that runs as long as the view is shown. A stream of changes from the store is the right tool, and it is a change to the engine that the owner left for later.

### The store lets a caller read the picks

```swift
public actor DefinitionStore {
    public private(set) var picks: Picks
}

public struct Picks: Hashable, Sendable {
    public private(set) var settings: [ServiceID: PickedSettings]
    public static let empty: Picks
    public var isEmpty: Bool { get }
}

public struct PickedSettings: Hashable, Sendable {
    public internal(set) var defaultScenarioID: ScenarioID?
    public internal(set) var responseMode: ResponseMode?
    public internal(set) var delayMillis: Int?
}
```

Both types exist, and the store has held its picks since `remember-picks`. This change makes them public for reading: the getter of `picks`, the dictionary of `Picks`, and the three settings. The initializers, the functions that add a pick, `ServicePick`, the record, and the functions that apply picks stay internal, so a caller can read the picks and cannot make or change them.

*Alternatives:* A second public type that copies the picks would keep the internal one free to change, at the price of two types that say the same. A function that answers for one service would cost the screens one step on the actor for each service. A way to ask whether anything is picked would enable the Reset action and nothing else.

### The lookups of the engine become public

Five members that exist get the access level `public`, with the documentation comments that they have:

| Member | The screens use it for |
|---|---|
| `Definitions.service(_:)` | The service of a route, and the service of a pick |
| `Definitions.defaultPlan` | The mark of the default plan |
| `Service.defaultScenario` | The default scenario on all three screens of the Services flow |
| `Service.errorScenario` | The mark of the error scenario |
| `Service.effectiveResponseMode` | The mode in which a service is handled |

Each one states a rule of `scenario-responses` or of `service-plans`, such as that the first scenario is the default scenario of a service that designates none. No requirement changes, so those capabilities get no delta.

*Alternatives:* Stating the rules again in `MockeyReduxUI` keeps the API of the engine as it is, and it lets a screen and the engine disagree after the next change to a rule.

### A row has an identity that holds when identifiers are shared

A row is identified by the identifier of its definition and by its position among the definitions with that identifier: the first service with `svc-customers` is `svc-customers` at 0, the second is `svc-customers` at 1. That identity is distinct in every reading, and it stays the same from one reading to the next as long as the definitions keep their order. No list is identified by an index.

The store picks for the first of several definitions with one identifier. A row at a position above 0 is therefore shown and cannot be used: a service opens no Service settings screen, a scenario cannot be chosen, and a plan can be neither applied nor picked. The row says that an earlier one has its identifier.

*Alternatives:* Listing the first one only hides a service that still answers requests, because routing goes by URL and not by identifier. Identifying rows by the identifier alone gives a list two rows with one identity, which SwiftUI does not support.

### The Services screen is a list that is searched

The screen is a `List` of the rows of the services with `searchable`. A function without state decides whether a row matches a search text: it trims the text, and it looks for it in the name, the mock URL pattern, the real URLs, and the tags, without regard to letter case. The screen filters when the text changes and when the model reads the store, and not in its `body`.

A row is a `NavigationLink` with the route of the Service settings screen. Assistive technologies read a row as one element, with one sentence that `Texts.swift` builds from the name, the mode, the default scenario, the delay, and the mark of the row. `ContentUnavailableView` says that there are no services, and its variant for a search says that nothing matches.

### Service settings is a form whose settings are picked as they change

The screen is a `Form` with the service at its top, then the response mode with the sentence that says how the service answers, the default scenario, and the delay.

- **Response mode**: A `Picker` in the menu style. Its binding reads the mode from the reading of the model and picks on a change, so the screen holds no copy of the mode.
- **Default scenario**: A `NavigationLink` with the route of the Scenarios screen, which shows the name of the default scenario. A service without scenarios gets a text in its place.
- **Delay**: A `TextField` with a number pad and a `Stepper` with steps of 100 ms, both on one draft. The draft belongs to a small observable editor that the screen keeps as state, so that the tests can drive it without a view and with a short pause. The draft takes the delay of the service when the screen appears and whenever that delay changes in a reading. A change by the person is brought into the range from 0 to 60,000. The editor picks the delay when the draft has been the same for 400 ms and differs from the delay of the service: each change cancels the task that waits and starts a new one. A draft that still waits is picked when the screen goes away. A pick that fails puts the draft back to the delay of the service.

The field of the delay is empty when the person begins to type, and its prompt shows the draft. A tap puts the cursor before or behind the digits of a field, depending on where it lands, and digits that are typed before the old ones state another delay than the person means. An empty field has no old digits. While the person types, the field shows what they typed, also a delay above the range. When the pause is over, the field shows the draft. The editor does not correct the text while the field reports it, because SwiftUI does not draw a field again whose corrected text is the text that the field had before. The digits of every script count. A text without a digit states no delay: nothing is picked for it, and the field shows the delay again when the person leaves it. A number pad has no key that ends the typing, so the navigation bar has a button that hides the keyboard while the field has the focus, and scrolling the form puts the keyboard away. The button shows a symbol and is named Hide Keyboard for assistive technologies. It is not named Done, because Done closes the view on the first screen of a flow.

Each setting is a row with a label and a value, which the style lays out. The menu and the stepper state their labels to assistive technologies themselves. Their own labels are therefore not shown, and the label that is shown is hidden from assistive technologies. The form has the identity of its service, so the state of one service is never shown for another.

*Alternatives:* A segmented control shows the three modes at once and has the most visible glass. Its labels do not follow the text size of the person, against decision 7 of the owner. An inline picker shows the modes as rows, which are content and no control. A slider cannot set 250 ms with any precision. A pick for each step of the stepper would write the record once for each step.

### A picked setting keeps its mark when a plan changed it

The screens compare the picks with the reading of the definitions. A setting is marked as picked when the picks state it for the service. Where the picked value is not the value of the definitions, a plan was applied after the pick. The Service settings screen then shows the value of the definitions, which is what the engine answers with, and it says which value was picked. The Reset picks screen lists what is remembered, so it shows the picked value, and it says that a plan changed the setting since. On the Scenarios screen, the default scenario and the picked scenario are then two rows with one mark each.

### The Scenarios screen is a list of buttons

Each row is a `Button` whose label shows the scenario and its marks. Choosing a row picks the scenario as the default scenario, and the screen stays. A row is disabled when an earlier scenario has its identifier. The style dims such a row, because the system does not dim texts that have the colors of their roles. The header of the list names the service. A note above the list says when the default scenario answers, for a service that is not handled in static mode. `ContentUnavailableView` says that a service has no scenario.

*Alternatives:* Going back after a choice, as a picker of the system does, hides the result of the pick. A screen that puts the service into static mode with the pick would pick a second setting that the person did not choose.

### The Plans screen has one disclosure group for each plan

Each plan is a `DisclosureGroup` in a `List`. Its label shows the plan, and its content shows the items, the two buttons, and the outcome when the plan was applied or picked last. The button that picks has the primary role of the style, and the one that applies has the secondary role, because a pick is what a person at a screen is given by `remember-picks`. A footer says what differs between the two.

An item shows its delay also when the delay is 0, because the item gives that delay to the service. Assistive technologies read the label of a plan as one element and an item as one sentence, and they read each button with the name of its plan, because every plan has the two buttons. The buttons of a plan whose identifier an earlier plan has are disabled. The screen keeps as state which plans are open.

*Alternatives:* A screen for one plan is a sixth screen, and the owner named five. A confirmation dialog on a tap offers both actions and shows no item. Swipe actions hide both.

### The Reset picks screen lists the picks and confirms the reset

The screen is a `List` of the services that have picks, each a `NavigationLink` with the route of the Service settings screen. A row shows each picked setting as a label with the picked value. A button with the destructive role of the style follows the list, with the explanation of a reset as its footer. It opens a `confirmationDialog`, whose destructive button calls the model. The dialog belongs to the button, so a system that presents it as a popover anchors it there. iOS 26 and later do that, and their dialog has no Cancel button: a tap outside it cancels. The tab shows the number of services with picks as its badge.

Without picks, the screen shows neither the list nor the button. `ContentUnavailableView` says that nothing is picked and where picks are made, so the reset cannot be chosen.

### One alert shows a failure

`MockeyView` shows `failure` of the model in one alert, with the overload that takes an optional item. The title says what was tried, and the message is the explanation of the error. Closing the alert clears the failure. The alert is on the tab view, so it shows over every tab, and the screens behind it show what the store holds by then, because the model states a failure after its reading.

### The style is one value with roles

```swift
struct Style: Sendable {
    var tint: Color
    var colors: Colors
    var text: TextStyles
    var spacing: Spacing
    var symbols: Symbols

    static let standard: Style
}

extension EnvironmentValues {
    @Entry var style = Style.standard
}
```

`Style.swift` is the one place. It holds every value of the look, the environment entry, and the two things that ask for Liquid Glass. `StyleRoles.swift` beside it holds the small views and modifiers that give a role to a component: the text of a role, the mark of a pick, the label of a response mode, the tags, the outcome of a plan, and the layouts of a row, such as a label with its value and a name with its marks. They read the style from the environment and state no value. A screen names roles only, so the requirement "The look is defined in one place" can be checked with a search.

The style is internal, and `MockeyView` sets its tint on the tab view, so the accent color of the app has no say. The default of the environment entry is one constant, so reading it never creates a value. A preview or a test can put another style into the environment, and that is the way to explore the style later.

The first values use the colors of the system, which follow the appearance and the Increase Contrast setting:

| Role | First value |
|---|---|
| Tint of controls, default scenario, default plan | `indigo` |
| Proxy mode | `gray`, symbol `arrow.up.forward` |
| Static mode | `blue`, symbol `doc.text` |
| Dynamic mode | `purple`, symbol `arrow.triangle.branch` |
| Picked setting | `orange`, symbol `pin.fill` |
| Default scenario | Symbol `checkmark` |
| Default plan | Symbol `star.fill` |
| Error scenario | `red`, symbol `exclamationmark.triangle` |
| Button that destroys something | `red` |
| Content that the person cannot use | 40 % of its opacity |
| Screen that says that a service has no scenario | Symbol `list.bullet` |
| Button that hides the keyboard | Symbol `keyboard.chevron.compact.down` |
| Everything of a plan was applied | `green`, symbol `checkmark.circle.fill` |
| A plan with skipped items or unresolved scenario names | `orange`, symbol `exclamationmark.triangle.fill` |
| Status code of a scenario | `green` from 200, `blue` from 300, `orange` from 400, `red` from 500, `gray` otherwise |
| Tabs | Symbols `server.rack`, `list.bullet.clipboard`, and `pin` |

| Text role | Text style |
|---|---|
| Name of a service, a scenario, or a plan | `body` |
| Detail of a row | `subheadline`, in the secondary color |
| Value of a setting beside its label | `body`, in the secondary color |
| Number, such as a delay or a status code | `subheadline` with monospaced digits |
| URL pattern | `footnote`, monospaced |
| Note and explanation | `footnote`, in the secondary color |
| Tag | `caption` |
| Title of an outcome | `headline` |

The spacing has four steps of 2, 4, 8, and 16 points.

*Alternatives:* Constants without an environment entry are simpler, and a preview could not show a second style beside the first. Colors in an asset catalog need resources in the package and are a second place. Extensions of `ShapeStyle` and `Font` read well where they are used, and they spread the roles over the types of SwiftUI.

### Liquid Glass comes from the system, and the style holds the one availability check

The standard components bring Liquid Glass on iOS 26 and later: the tab bar, the navigation bars and their buttons, the search field, the menu of the picker, the alert, and the confirmation dialog. The screens leave them as they are. They set no background on a bar and no background under a list, so the effect at the edge of a scroll view is the one of the system.

The buttons of the screens get their style from a role of the style:

| Role | iOS 26 and later | Earlier |
|---|---|---|
| Primary: pick a plan | `.glassProminent` | `.borderedProminent` |
| Secondary: apply a plan | `.glass` | `.bordered` |
| Destructive: reset the picks | `.glass` in the color of the style for a button that destroys something, with the destructive role of the button | `.bordered` in that color, with the destructive role of the button |

One modifier in `Style.swift` takes the role and holds the check for iOS 26. A tint that is set on a view also colors a button with the destructive role, on both kinds of system, and `MockeyView` sets the tint of the style. The modifier therefore gives such a button the color of the style for it as the tint of the button, so the button shows that it destroys something. One view in `Style.swift` lays buttons out side by side. On iOS 26 and later it puts them into a `GlassEffectContainer`, because glass does not sample other glass, with the spacing of the style as the spacing of the container. No other file has an availability check.

Marks, tags, and rows are content. They get no `glassEffect`, and nothing that only informs is interactive. The glass button styles follow Reduce Transparency, Increase Contrast, and Reduce Motion as the system has it, and the module adds nothing of its own to that.

*Alternatives:* iOS 26 as the platform would need no fallback, and the owner decided on iOS 18. Glass on the marks would put glass on content, which the guidance of the system advises against. A glass button in a toolbar would need no check, and neither the buttons of a plan nor the reset belong to a bar.

### The texts are plain strings in one place

`Texts.swift` holds every text of the screens as a constant or as a function that returns a `String`, such as the text for a delay. A screen gives SwiftUI those strings and no literal. SwiftUI shows a string as it is and looks up nothing, so no text comes from the localizations of the app. `MockeyView` sets the locale of its content to `en_US`, and the content of each screen lays out from left to right, so numbers and the order of a row match the English texts.

The layout direction is set on the content of each screen, by the modifier that maps the routes: on the first screen of a stack, and on every screen that a route shows. It is not set around a navigation stack or around the tab view. A screen that a stack pushes takes its direction from the stack and not from the first screen, so each screen is given the direction itself. A direction that is set around a stack reaches the bars of the system only in part: in an app that is written from right to left, the back button then sits on the left with an indicator that points to the right, and a list that changes while it is pushed, as the form of the Service settings screen does when it creates the editor of the delay, is drawn mirrored, texts included. With the direction on the content, the tab bar, the navigation bar, and the place of the Done button follow the direction of the app, as the system lays them out.

The texts that the system supplies for its own controls, such as the back button and the Cancel button of a search, follow the language of the app, and the bars that the system supplies follow its direction. `screen-style` requires English of the texts that the screens state, and left to right of the content of the screens.

When the screens get more languages, the constants become `LocalizedStringResource` values with the bundle of the module, and the module gets a String Catalog. The screens do not change for that.

*Alternatives:* Literals are the usual way, and each is looked up in the catalog of the app: an app that runs in German and has a text for `Services` would show one German tab. A String Catalog in the module with the bundle on every text is right for a library with several languages. For one language it adds resources, a default localization in the manifest, and a catalog to keep in step. The layout direction around the tab view states it once, and it is what mirrors a pushed form and turns the back indicator the wrong way. No direction at all is the simplest, and it puts the value of a row on the left of its English label in an app that is written from right to left.

### Dynamic Type and the iPad come from the standard components

Every text role is a text style, so every text follows the text size. A name has no line limit. A row stacks its lines. Role views of the style lay out a label with its value and the details of a row with `ViewThatFits`, so what does not fit side by side stands one above the other. They do not use `LabeledContent`, which does not stack at the accessibility text sizes on iOS 18. At those sizes, the marks of a name stand below the name, which needs the whole width then. A label inside a row has a label style of the style, because a list gives the symbol of a label a column of its own. A size that belongs to a text, such as the width of a symbol, is a `@ScaledMetric`. No screen has a fixed height, and none asks for a size class or for the kind of device. On an iPad, the tab bar is where iPadOS puts it, and the stacks and the lists fill the window that the view is given.

### Previews use data that the module builds

`PreviewData.swift`, which is compiled for debug builds only, builds definitions in code with the public initializers of the engine: services in all three modes, a service without scenarios, a plan that is the default plan, and a plan with an item for a service that does not exist. `ScreenModel` has an internal initializer that takes a reading, which the previews and the tests use. Picks can be read and not created outside the engine, so the preview data makes them with a store with in-memory storage, and a host view of the same file gives a screen a model that has read such a store. Each screen has previews for its states, among them an empty one, one with picks, one in the dark appearance, and one at the largest text size.

### A second test target tests what is no view

`MockeyReduxUITests` uses Swift Testing and imports `MockeyReduxUI` as testable. It covers the router, the model with a store, the rows, the search, the texts, and the style, where it checks that every symbol of the style exists on the system. It also holds the code of the README for the screens. The views are checked in their previews, on a simulator with iOS 18.6 and on one with iOS 27.0.

The sources lie in folders by their part:

```
Sources/MockeyReduxUI/
    MockeyView.swift
    Navigation/   Flow.swift, Route.swift, Router.swift, RouteDestinations.swift
    Model/        ScreenModel.swift, StoreReading.swift, Rows.swift, ServiceSearch.swift,
                  DelayEditor.swift, PlanOutcome.swift, Failure.swift
    Screens/      ServicesScreen.swift, ServiceSettingsScreen.swift, ScenariosScreen.swift,
                  PlansScreen.swift, PicksScreen.swift
    Style/        Style.swift, StyleRoles.swift
    Texts/        Texts.swift
    Preview/      PreviewData.swift
Tests/MockeyReduxUITests/
```

`MockeyReduxUI.swift`, which only gave the target a source file, is removed.

## Risks / Trade-offs

- [An app with a deployment target below iOS 18 cannot use the package anymore] → `CHANGELOG.md` marks the change as breaking. Such an app stays on 1.0.0-alpha.3, which has everything of the engine but the picks that can be read.
- [A Mac compiles `MockeyReduxUI` without its screens, so `swift build` succeeds while the screens do not compile] → The tasks of this change, `AGENTS.md`, and `.github/copilot-instructions.md` name the `xcodebuild` commands as the check for the screens. The lint workflow reads the sources as text and is not affected.
- [A screen shows a setting that the app changed in code a moment ago] → Five events read the store again, and a pick that names something that is gone fails, says so, and reads the store. `README.md` says when the screens read the store.
- [No test draws a view] → What decides something lies in the router, the model, the rows, the search, and the texts, which are tested. Each screen has previews for its states.
- [The public API of the engine grows, and public API is hard to take back] → Everything that is added reads. The record of picks and the functions that make and apply picks stay internal.
- [The look for iOS 18 and the look with Liquid Glass drift apart] → One modifier and one view hold both branches, and the previews are checked on both systems.
- [A glass button in a row of a list looks different from one over content that scrolls] → The buttons use the standard styles of the system and no glass of the module. The roles are in one place, so another style or another place for a button is one change.
- [The texts are no localization keys, so nothing extracts them for a translation] → That is what keeps them English. They are in one file, and the way to more languages is described above.
- [A system text, such as the Cancel button of a search, is in the language of the app] → Accepted. The texts that the screens state are English.
- [A delay that was typed is picked a moment later, and the person leaves the screen before that] → The screen picks a draft that waits when it goes away.
- [A document that gives one identifier to several definitions] → Every row has its own identity, and only the first can be used, as the store has it. A server writes no such document.
- [A view that is created again with another store keeps the first store] → The documentation comment of `MockeyView` says so and names `id(_:)`.
- [Definitions with hundreds of services and long response bodies] → The rows are derived once for each reading, the lists are lazy, and no screen shows a response body.
- [The names of the symbols are texts, and a symbol that does not exist draws nothing] → A test checks every symbol of the style on the simulator.
- [An app pushes the view onto a navigation stack of its own, and nothing is shown] → The documentation comment of `MockeyView` and `README.md` say that the view is presented or given a place of its own, and that it cannot be pushed.
- [In an app that is written from right to left, the bars of the system and the content of a screen have two directions] → Each is laid out as a whole, and nothing is drawn mirrored. The direction is set in one modifier, so a later decision for one direction is one change.

## Migration Plan

An app raises its deployment target to iOS 18, or it stays on 1.0.0-alpha.3. Nothing else changes for an app that uses the engine: no signature changes, custom storage needs no change, and no stored file changes.

An app that wants the screens imports `MockeyReduxKit` or `MockeyReduxUI`, and it presents `MockeyView(store:)` with the store that its engine uses.

Going back means reverting the change. No file that the package writes has another form, so nothing is left behind.

## Open Questions

- Whether a workflow of GitHub Actions should build the package for iOS and run the tests of the screens. Today only the lint workflow runs.
- Whether an app should be able to set the tint or the whole style. The style is internal until its roles have settled.
- Whether the Scenarios screen should lead to a screen that shows the response of a scenario, which would be a sixth screen.
