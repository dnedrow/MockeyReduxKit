# screen-style Specification

## Purpose

Defines the look of the screens and what keeps it consistent: one internal definition of colors, text styles, spacing, and symbols by their roles, standard components whose controls are enabled for Liquid Glass, system fonts that follow the text size of the person, colors that follow the appearance, screens that fit an iPhone and an iPad, texts in English, and what assistive technologies are told.

## Requirements

### Requirement: The look is defined in one place
The module SHALL define the look of the screens in one place: the colors, the text styles, the spacing, the symbols, and the styles of the buttons, each under the name of the role that it plays. Every screen and every component SHALL take its look from those roles. Outside that one place, no screen and no component SHALL state a color, a font, a spacing value, the name of a symbol, or the style of a button.

#### Scenario: A role is changed
- **WHEN** the color of the role for a picked setting is changed in the definition of the style
- **THEN** every mark of a picked setting has the new color on every screen, and no other source file was changed

#### Scenario: Nothing states a look of its own
- **WHEN** the sources of the screens and of their components are searched for colors, fonts, spacing values, names of symbols, and styles of buttons
- **THEN** none is found outside the definition of the style

### Requirement: One look for one role
A response mode, a picked setting, the default scenario, the error scenario, the default plan, and the outcome of a plan SHALL each look the same wherever a screen shows them: the same symbol, the same color, and the same text style.

#### Scenario: Response mode on two screens
- **GIVEN** the service `Customers` in static mode
- **WHEN** the Services screen and the Service settings screen of `Customers` are shown
- **THEN** both show the static mode with the same symbol and the same color

#### Scenario: Mark of a pick on three screens
- **GIVEN** `gold` was picked as the default scenario of `Customers`
- **WHEN** the Services screen, the Service settings screen of `Customers`, and the Scenarios screen of `Customers` are shown
- **THEN** the mark of the pick has the same symbol and the same color on all three

### Requirement: An app cannot change the look
The style SHALL be internal to the module: the public API of the module SHALL offer no way to read the style or to replace it. The view SHALL use the tint of the style, and not the accent color of the app.

#### Scenario: App with an accent color of its own
- **GIVEN** an app whose accent color is red
- **WHEN** the app shows the view
- **THEN** the controls of the screens have the tint of the style

#### Scenario: Public API of the module
- **WHEN** the public API of the module is listed
- **THEN** it holds the view and its initializer, and nothing of the style

### Requirement: Standard components
The screens SHALL be built from the standard components of SwiftUI for tabs, navigation, lists, forms, search, pickers, steppers, text fields, buttons, disclosure groups, alerts, confirmation dialogs, and empty states. They SHALL draw no control of their own.

#### Scenario: No control of its own
- **WHEN** the sources of the screens are reviewed
- **THEN** every control is a standard component of SwiftUI, and none is drawn or assembled from gestures

### Requirement: Controls are enabled for Liquid Glass
On a system that has Liquid Glass, which is iOS 26 and iPadOS 26 and later, the controls of the screens SHALL show it. The bars, the search field, the menus, the alerts, and the confirmation dialogs SHALL have it as the system gives it to standard components, and the buttons of the screens SHALL use the glass button styles of the system. Buttons that stand side by side SHALL be rendered as one group of glass.

#### Scenario: Buttons of a plan
- **GIVEN** a device with iOS 26 or later
- **WHEN** the Plans screen shows the buttons that apply and pick a plan
- **THEN** both are glass buttons of the system, the one that picks in the prominent style, and both belong to one group of glass

#### Scenario: Button that resets the picks
- **GIVEN** a device with iOS 26 or later, and a setting is picked
- **WHEN** the Reset picks screen is shown
- **THEN** the button that resets the picks is a glass button of the system that shows that it destroys something

#### Scenario: Bars and search
- **GIVEN** a device with iOS 26 or later
- **WHEN** the Services screen is shown
- **THEN** the tab bar, the navigation bar with its Done action, and the search field have the Liquid Glass of the system

### Requirement: The same controls on a system without Liquid Glass
On a system without Liquid Glass, the same controls SHALL have the standard look of that system: the buttons of the screens the bordered button styles, and the bars and the other controls the look that the system gives them. Every control SHALL be at the same place and do the same on both kinds of system.

#### Scenario: Buttons of a plan on iOS 18
- **GIVEN** a device with iOS 18
- **WHEN** the Plans screen shows the buttons that apply and pick a plan
- **THEN** both are bordered buttons, the one that picks in the prominent style, and they apply and pick the plan as on a later system

#### Scenario: Button that resets the picks on iOS 18
- **GIVEN** a device with iOS 18, and a setting is picked
- **WHEN** the person chooses the button that resets the picks
- **THEN** the screen asks for the confirmation, as it does on a later system

### Requirement: What only informs is not glass
A row, a mark, a tag, and every other part of a screen that only informs SHALL NOT be glass, and it SHALL NOT react to a touch as a control does. The screens SHALL NOT cover a bar of the system with a background of their own, and they SHALL NOT turn Liquid Glass off.

#### Scenario: Mark of a pick
- **GIVEN** a device with iOS 26 or later, and a delay was picked for `Customers`
- **WHEN** the Services screen is shown
- **THEN** the mark of the pick and the mark of the response mode are drawn without glass

#### Scenario: Content under a bar
- **GIVEN** a device with iOS 26 or later, and more services than fit on the screen
- **WHEN** the person scrolls the list of the Services screen
- **THEN** the rows pass under the bars with the effect that the system gives them, and no background of the screens lies between

### Requirement: Liquid Glass follows the settings of the person
With Reduce Transparency, Increase Contrast, or Reduce Motion turned on, the controls of the screens SHALL change as the standard controls of the system do, and every label SHALL stay legible.

#### Scenario: Reduce Transparency
- **GIVEN** a device with iOS 26 or later on which Reduce Transparency is turned on
- **WHEN** the Plans screen shows the buttons that apply and pick a plan
- **THEN** the buttons are drawn as the system draws glass buttons with that setting, and their labels are legible

### Requirement: System fonts in Dynamic Type text styles
Every text of the screens SHALL use a system font in a Dynamic Type text style, and no fixed font size. Every text SHALL follow the text size that the person set, also at the accessibility sizes.

#### Scenario: Larger text
- **WHEN** the text size is raised from the default to the largest accessibility size
- **THEN** every text of every screen is shown larger

#### Scenario: No fixed size
- **WHEN** the definition of the style is reviewed
- **THEN** every text style is a Dynamic Type text style of a system font, and none states a size in points

### Requirement: Nothing is cut off at large text sizes
At every text size, the name of a service, of a scenario, and of a plan SHALL be shown in full, on as many lines as it needs. A row SHALL grow with its text, and what stands side by side at the default size SHALL be stacked where it no longer fits.

#### Scenario: Long name at the largest size
- **GIVEN** a service whose name has 60 characters, and the largest accessibility text size
- **WHEN** the Services screen is shown
- **THEN** the row shows the whole name on several lines

#### Scenario: Setting and its value
- **GIVEN** the largest accessibility text size
- **WHEN** the Service settings screen is shown
- **THEN** the name of each setting and its value are both shown in full, one above the other where they do not fit side by side

### Requirement: The screens fit an iPhone and an iPad
The screens SHALL fit the space that the app gives the view: on an iPhone and on an iPad, in the portrait and in the landscape orientation, and in a window of any size that iPadOS offers. They SHALL lay out by the space that they are given and not by the kind of device, and no content SHALL be cut off.

#### Scenario: iPhone in landscape
- **WHEN** an iPhone that shows the Service settings screen is turned to landscape
- **THEN** the screen shows the same content, and nothing is cut off

#### Scenario: Window on an iPad that is made narrower
- **GIVEN** an iPad that shows the Plans screen in a window
- **WHEN** the person makes the window as narrow as iPadOS allows
- **THEN** the screen shows the same plans, items, and buttons, and nothing is cut off

### Requirement: Colors follow the appearance
The colors of the style SHALL follow the light and the dark appearance and the Increase Contrast setting of the system. No screen SHALL show a color that was chosen for one appearance only.

#### Scenario: Dark appearance
- **WHEN** the screens are shown in the dark appearance
- **THEN** every text, symbol, and mark is as legible as in the light appearance, on the backgrounds of the system

### Requirement: Color is never the only sign
What a color tells SHALL also be told by a symbol or by a text: the response mode, a picked setting, the default scenario, the error scenario, the default plan, and whether everything of a plan was applied.

#### Scenario: Response modes without color
- **WHEN** the screens are shown without colors
- **THEN** the proxy mode, the static mode, and the dynamic mode can be told apart by their symbols and by their names

#### Scenario: Outcome of a plan without color
- **WHEN** the outcome of a plan with a skipped item is shown without colors
- **THEN** the screen still says in words that an item was skipped

### Requirement: What assistive technologies are told
Every mark that is a symbol without a text SHALL have a text for assistive technologies that says what it marks. A row SHALL be read as one element that states what the row shows, and a symbol that only decorates SHALL be left out.

#### Scenario: Row of a service
- **GIVEN** the service `Customers` in static mode with the default scenario `gold` and a delay of 250 ms, for which a setting is picked
- **WHEN** VoiceOver reads the row of `Customers` on the Services screen
- **THEN** it reads the name, the static mode, the default scenario `gold`, the delay of 250 ms, and that the service has picks, as one element

#### Scenario: Mark of the default scenario
- **WHEN** VoiceOver reads the row of the default scenario on the Scenarios screen
- **THEN** it says that the scenario is the default scenario

### Requirement: The texts are in English
The texts that the screens state SHALL be in English, whatever the language of the app and of the device is, and the screens SHALL NOT take a text from the localizations of the app. The content of each screen SHALL lay out from left to right. The screens SHALL leave the direction of the bars that the system supplies, such as the tab bar and the navigation bar, to the app. The names and the texts of definitions SHALL be shown as the definitions state them.

#### Scenario: App in another language
- **GIVEN** an app that runs in German, and whose own localization holds a German text for `Services`
- **WHEN** the app shows the view
- **THEN** the first tab is titled `Services`

#### Scenario: Name of a definition
- **GIVEN** a service with the name `Kundenverzeichnis`
- **WHEN** the Services screen is shown
- **THEN** the row shows `Kundenverzeichnis`

#### Scenario: Device with a language that is written from right to left
- **GIVEN** a device whose language is written from right to left
- **WHEN** the app shows the view
- **THEN** the content of each screen lays out from left to right
- **AND** the tab bar and the navigation bar are laid out as the system lays them out for that language

#### Scenario: Screen that a stack pushes on such a device
- **GIVEN** a device whose language is written from right to left
- **WHEN** a person opens the Service settings screen of a service
- **THEN** the content of that screen lays out from left to right, and its texts read as they do on any other device
