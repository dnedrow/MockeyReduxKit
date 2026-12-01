# Proposal

## Why

`MockeyReduxUI` is meant for the screens on which a person chooses how a service answers, and it still has none. An app that embeds the engine has to build such screens itself, or it can change a service in code only. The `remember-picks` change gave the engine what a screen calls: the picks, the plan that is picked, and the operation behind a Reset action. It left the screens to a later change, together with two questions that only screens can answer: whether a caller can read what is picked, and whether a screen learns that the definitions changed.

## What Changes

- Add `MockeyView`, a SwiftUI view that an app creates for a `DefinitionStore` and shows on an iPhone or an iPad. It is the whole public API of `MockeyReduxUI`.
- Give the view three tabs, one for each flow of screens, and each with a navigation stack of its own:
  - **Services**: The Services screen lists the services and searches them. A service opens the Service settings screen, which shows the response mode, the default scenario, and the delay of that service. The default scenario opens the Scenarios screen, which lists the scenarios of the service.
  - **Plans**: The Plans screen lists the plans with their items. A plan is applied, which lasts until the app ends, or picked, which is remembered. The screen shows what the report of the plan says.
  - **Picks**: The Reset picks screen lists what is picked for which service, and it takes all picks back after a confirmation.
- Change the store through picks and plans only. A response mode, a delay, and a default scenario are picked for one service, and a plan is applied or picked. The screens import no document, and they edit no definition.
- Show what is picked: a mark on every picked setting and on every service that has picks, and the number of those services on the Picks tab.
- Let a caller read the picks. `DefinitionStore` gets a `picks` property, and the picks become a public value that can be read and not changed. That answers the first question that `remember-picks` left open.
- Add no way for a screen to learn that the definitions changed, which answers the second question. The screens read the store when the view appears, when a tab is selected, when the app becomes active again, when a person pulls down on a list, and after every change that they make themselves.
- Make public the lookups with which the engine finds a service by its identifier, the default scenario and the error scenario of a service, the mode in which a service is handled, and the default plan. The screens then show what the engine does, and no rule is stated a second time. No behavior changes.
- Navigate with values. A route names a screen and the service that it shows, one place maps every route to its screen for all three stacks, and a router holds the selected tab and the path of each tab, so that code can navigate as well.
- Build the screens from standard SwiftUI components, with the system fonts in Dynamic Type text styles.
- Enable the controls for Liquid Glass. On iOS 26 and later, the bars, the search field, the menus, and the other standard controls have the Liquid Glass of the system, and the buttons of the screens use its glass button styles. On earlier systems, the same controls have the standard look of that system. Rows and marks are content, and they get no glass.
- Define the look in one place. A style that is internal to the module names the colors, the text styles, the spacing, the symbols, and the styles of the buttons by the role that each plays, and every component takes its look from it. The first look uses system colors, with indigo as the tint. An app cannot change the style yet.
- **BREAKING**: Raise the platform of the package from iOS 15 to iOS 18. An app with an earlier deployment target can no longer use the package, and that holds for `MockeyReduxLib` alone as well.
- Compile the sources of `MockeyReduxUI` for iOS and iPadOS only, which are the only platforms that the package runs on. A Mac still builds the package and runs the tests of the engine, as it does today, and the screens are built and tested for an iOS Simulator.
- Add a test target for `MockeyReduxUI`, and describe the screens and the picks that can be read in `README.md`.

These stay out of this change: importing a document on a screen; creating, editing, and deleting definitions; a screen that shows the response of one scenario; taking back a single pick; picking which twist configuration is enabled; a history of requests; a style that an app sets; texts in other languages than English; and every platform other than iOS and iPadOS.

These points come from the owner of the project, and `design.md` takes them over:

- The five screens, grouped into the three tabs above, with the Service settings screen between the Services screen and the Scenarios screen.
- A tab view with one navigation stack for each tab, a hashable route, one central place for the navigation destinations, and an observable router for navigation in code.
- Standard SwiftUI components, the system fonts, and Dynamic Type text styles.
- Controls such as buttons are enabled for Liquid Glass.
- A style system that is private to the module, defined in one place, and assigned to the individual components. The design chooses its first colors, and the style is explored further later.
- iOS 18 as the platform. The package runs on iOS and iPadOS and on nothing else, so no other platform is taken into account.
- The picks can be read, and the store sends no notification of a change.

These points are open, and `design.md` decides them:

- How a Mac keeps building a package whose screens need iOS 18, when the Mac builds the package for macOS 12.
- How an app closes the view.
- How a delay is entered, and when it is picked.
- What the screens show when a plan that was applied has changed a picked setting.
- What the screens do with definitions that share an identifier, which a document can hold.
- How the texts stay English in an app that is localized.
- Which controls show Liquid Glass, and how they look on iOS 18, which has none.
- The first values of the style.

## Capabilities

### New Capabilities

- `screen-navigation`: The view that an app shows for a definition store: its three tabs and the navigation stack of each, which screen leads to which, what becomes of a screen whose service is gone, when the screens read the store again, how a failure is shown, and how the view is closed.
- `service-screens`: The Services, Service settings, and Scenarios screens: what they show of a service and of its scenarios, how services are searched, how a response mode, a delay, and a default scenario are picked, and how picked settings are marked.
- `plans-screen`: The Plans screen: what it shows of a plan and of its items, how a plan is applied or picked, and how the screen shows what the report of the plan says.
- `picks-screen`: The Reset picks screen and the Picks tab: what the screen lists as picked, how the tab counts the services that have picks, and how all picks are taken back after a confirmation.
- `screen-style`: The look of the screens: one internal definition of colors, text styles, spacing, and symbols by their roles, standard components whose controls are enabled for Liquid Glass, system fonts that follow the text size of the person, colors that follow the appearance, screens that fit an iPhone and an iPad, texts in English, and what assistive technologies are told.

### Modified Capabilities

- `service-picks`: A caller can read the picks: for each service that has a pick, which of its settings were picked, and the picked values. No requirement that exists changes.

## Impact

- **Public API of `MockeyReduxUI`**: `MockeyView` and its initializer, which takes the store. Nothing else is public.
- **Public API of `MockeyReduxLib`**: `DefinitionStore` gets the property `picks`. `Picks` and `PickedSettings`, which are internal today, become public and can only be read. Five lookups become public: `Definitions.service(_:)`, `Definitions.defaultPlan`, `Service.defaultScenario`, `Service.errorScenario`, and `Service.effectiveResponseMode`. No signature that exists changes, and the record of picks stays internal.
- **Apps**: An app needs a deployment target of iOS 18 or later, which is **BREAKING**. An app that stays below it stays on 1.0.0-alpha.3.
- **`Package.swift`**: The platform becomes iOS 18, and the test target `MockeyReduxUITests` is added. No new dependency.
- **Build and tests**: `swift build` and `swift test` on a Mac build and test the engine as before, and they compile `MockeyReduxUI` without its screens. The screens and their tests need `xcodebuild` with an iOS Simulator as the destination. The lint workflow does not change.
- **`MockeyEngine`, the document format, and stored files**: Do not change.
- **Tests**: New suites in `MockeyReduxLibTests` for reading the picks and for the lookups that become public. The new target tests the router, the model behind the screens, the search, and the texts that the screens build. The views themselves are checked in previews.
- **Documentation**: `README.md` states the new platform, shows how an app presents the view, and describes how the picks are read. `CHANGELOG.md` lists the change. `AGENTS.md` and `.github/copilot-instructions.md` describe the screens, the second test target, and the commands that validate them.
- **`mockey-kt`**: Is not changed. The screens use its names for what they show: service, scenario, plan, response mode, default scenario, and delay.
