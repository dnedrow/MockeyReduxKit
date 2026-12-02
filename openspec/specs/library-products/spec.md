# library-products Specification

## Purpose

Defines the library products of the package: which products an app can depend on, which module each product gives the app to import, and what an app gets from the umbrella module.

## Requirements

### Requirement: The library products of the package
The package SHALL offer three library products to an app and to another package: `DeviceMockeyLib` with the engine, `DeviceMockey` with the screens, and `MockeyReduxKit` with both. It SHALL offer no other library product.

#### Scenario: Products of the package
- **WHEN** the library products of the package are listed
- **THEN** they are `MockeyReduxKit`, `DeviceMockeyLib`, and `DeviceMockey`, and no other

### Requirement: A product has the name of its module
Each library product SHALL give an app one module to import, and the product SHALL have the name of that module.

#### Scenario: Module of each product
- **WHEN** the modules that the three products give an app are listed
- **THEN** each product gives one module, and the module has the name of its product

#### Scenario: App that uses the engine alone
- **GIVEN** an app that depends on the product `DeviceMockeyLib` only
- **WHEN** a source file of the app imports `DeviceMockeyLib`
- **THEN** the file can create a definition store and an engine for it

#### Scenario: App that shows the screens
- **GIVEN** an app that depends on the products `DeviceMockeyLib` and `DeviceMockey`
- **WHEN** a source file of the app imports `DeviceMockeyLib` and `DeviceMockey`
- **THEN** the file can create a definition store and the view of the screens for it

### Requirement: The umbrella module gives an app the engine and the screens
An app that imports the module `MockeyReduxKit`, and no other module of the package, SHALL have the public API of the modules `DeviceMockeyLib` and `DeviceMockey`.

#### Scenario: App that imports the umbrella module
- **GIVEN** an app that depends on the product `MockeyReduxKit` only
- **WHEN** a source file of the app imports `MockeyReduxKit` and no other module of the package
- **THEN** the file can create a definition store and the view of the screens for it
