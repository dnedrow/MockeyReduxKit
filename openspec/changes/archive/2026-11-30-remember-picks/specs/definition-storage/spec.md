# Spec Delta

## ADDED Requirements

### Requirement: The record of picks is a file beside the definitions document
A storage that keeps a file SHALL keep the picks in a record of their own: a second file in the directory of the file of the definitions document. It SHALL NOT change the file of the document for a pick. The file of the record SHALL NOT exist before a pick is made, and it SHALL be removed when the picks are taken back and when a document is imported.

#### Scenario: A pick leaves the file of the document as it is
- **GIVEN** a document was imported with a storage that keeps a file
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** the file of the document is byte-identical, and its directory holds one more file, which is the record of picks

#### Scenario: No record before the first pick
- **WHEN** a document is imported with a storage that keeps a file
- **THEN** the directory of the file holds the file of the document and nothing else

#### Scenario: Taking the picks back removes the record
- **GIVEN** a delay of 500 ms was picked for `Customers` with a storage that keeps a file
- **WHEN** the picks are taken back
- **THEN** the directory of the file holds the file of the document and nothing else

#### Scenario: An import removes the record
- **GIVEN** a delay of 500 ms was picked for `Customers` with a storage that keeps a file
- **WHEN** a document is imported
- **THEN** the directory of the file holds the file of the document and nothing else

### Requirement: No partially written record
A reader of the file of the record SHALL never see a partially written record, including when the app is ended while a pick is being saved. After such an end, the system SHALL start with the picks from before that pick, or with that pick as well.

#### Scenario: App ended during a pick
- **GIVEN** a delay of 500 ms was picked for `Customers` with a storage that keeps a file
- **WHEN** the app is ended while a pick of the static mode for `Customers` is being saved, and the app starts again
- **THEN** `Customers` has a delay of 500 ms, and it is in static mode or in the mode that a start without that pick gives

### Requirement: A storage keeps the record of picks
The system SHALL ask its storage for the record of picks at startup. It SHALL give the storage the record whenever a pick is made, and it SHALL tell the storage to keep none whenever the picks are taken back or a document is imported. It SHALL give the storage no definitions for a pick. A storage that a caller supplied SHALL make picks last from one start to the next when it gives back the record that it was given last.

#### Scenario: Storage of the caller is given the record
- **GIVEN** the system was started with a storage that the caller supplied, which records what it is given
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** the storage has been given a record of picks, and it has been given no definitions

#### Scenario: Storage of the caller gives the record back
- **GIVEN** a system with a storage that the caller supplied, in which a delay of 500 ms was picked for `Customers`
- **WHEN** another system starts with what that storage holds
- **THEN** `Customers` has a delay of 500 ms in the current definitions

#### Scenario: Storage of the caller is told to keep no record
- **GIVEN** the system was started with a storage that the caller supplied, which records what it is given, and a delay of 500 ms was picked for `Customers`
- **WHEN** the picks are taken back
- **THEN** the storage has been told to keep no record, and it has been given no definitions

## MODIFIED Requirements

### Requirement: Import replaces the current definitions
Importing a definitions document SHALL put the definitions of the document, with the default plan of the document applied as the service-plans capability defines it, in the place of all current definitions. Nothing of the definitions from before the import SHALL remain, also not the settings that a plan or a pick gave to services, and every definition of the document SHALL keep the identifier that the document gives it.

#### Scenario: Import into empty definitions
- **GIVEN** the current definitions are empty
- **WHEN** a document with two services, a plan, and a twist configuration is imported, which designates no default plan
- **THEN** the current definitions are those of the document, with the same identifiers and in the same order

#### Scenario: Import of a document with a default plan
- **GIVEN** the current definitions are empty
- **WHEN** a document is imported in which `Customers` is in dynamic mode, and whose default plan has an item for `Customers` with the mode static
- **THEN** `Customers` is in static mode in the current definitions, and everything that the plan does not change is as the document states it, with the same identifiers and in the same order

#### Scenario: Import over existing definitions
- **GIVEN** the current definitions hold the service `Orders` and the plan `All static`
- **WHEN** a document that holds only the service `Customers` is imported
- **THEN** the current definitions hold the service `Customers` and nothing else

#### Scenario: Same document twice
- **GIVEN** a document was imported
- **WHEN** the same document is imported again
- **THEN** the current definitions are the same as after the first import, with the same identifiers

#### Scenario: Import after a pick
- **GIVEN** a delay of 500 ms was picked for `Customers`
- **WHEN** a document is imported in which `Customers` has a delay of 100 ms, and which designates no default plan
- **THEN** `Customers` has a delay of 100 ms in the current definitions

### Requirement: A refused document changes nothing
When an imported document is refused, the import SHALL fail with the fault of the document. The current definitions, the picks, and what the storage holds SHALL be as they were before the import.

#### Scenario: Document of a newer format
- **GIVEN** the current definitions hold the service `Orders`, and they are stored in a file
- **WHEN** a document with the format version 2 is imported
- **THEN** the import fails with a fault that states the format version, the current definitions still hold the service `Orders`, and the file is byte-identical

#### Scenario: Refused document after a pick
- **GIVEN** a delay of 500 ms was picked for `Customers` with a storage that keeps a file
- **WHEN** a document with the format version 2 is imported
- **THEN** the import fails, `Customers` still has a delay of 500 ms, and the file of the document and the file of the record are byte-identical

### Requirement: Imports take effect one at a time
The system SHALL apply imports one after the other, and it SHALL apply a plan and make a pick before an import or after it, and never during it. After imports that were requested at the same time, the current definitions SHALL be the ones that the import of one of the documents gives, complete, and the storage SHALL hold the definitions of that same document.

#### Scenario: Two imports at the same time
- **WHEN** two different documents are imported at the same time
- **THEN** the current definitions are the ones that the import of one of the two documents gives, and the storage holds the definitions of that document

#### Scenario: A plan and an import at the same time
- **GIVEN** the current definitions hold the plan `Error path`
- **WHEN** `Error path` is applied and a document that holds the same plan is imported at the same time
- **THEN** the current definitions are the ones that the import gives, with or without `Error path` applied to them

#### Scenario: A pick and an import at the same time
- **GIVEN** the current definitions hold the service `Customers`
- **WHEN** a delay of 500 ms is picked for `Customers`, and a document in which the same service has a delay of 100 ms is imported at the same time
- **THEN** the current definitions are the ones that the import gives, in which `Customers` has a delay of 100 ms, or those with the pick made on them, in which it has a delay of 500 ms

### Requirement: Definitions survive a relaunch
With a storage that keeps a file, the definitions of the document that was imported last SHALL be there again when the app starts again with the same file: the current definitions after the start SHALL equal the ones that the import gave, with the picks that were made since applied to them as the service-picks capability defines it. The settings that a plan gave to services since the import SHALL be gone after the start.

#### Scenario: Start after an import
- **GIVEN** a document was imported with a storage that keeps a file
- **WHEN** the app starts again with a storage for the same file
- **THEN** the current definitions equal the ones that the import gave, with the same identifiers and in the same order

#### Scenario: Start after a plan was applied
- **GIVEN** a document with the default plan `Gold path` was imported with a storage that keeps a file, and the plan `Error path` was applied afterwards
- **WHEN** the app starts again with a storage for the same file
- **THEN** the current definitions equal the ones that the import gave, and the services have the settings of `Gold path`

#### Scenario: Start after a pick
- **GIVEN** a document was imported with a storage that keeps a file, and a delay of 500 ms was picked for `Customers` afterwards
- **WHEN** the app starts again with a storage for the same file
- **THEN** `Customers` has a delay of 500 ms, and everything else of the current definitions equals what the import gave

### Requirement: The stored file is a definitions document
The file in which a storage keeps the definitions SHALL be one definitions document, as the definitions-document capability defines it. The file SHALL hold nothing but that document: picks are kept beside it, and not in it.

#### Scenario: Reading the file as a document
- **GIVEN** a document was imported with a storage that keeps a file
- **WHEN** the file is read as a definitions document
- **THEN** the definitions that were read equal those of the imported document

### Requirement: Loading at startup
At startup the system SHALL make the definitions of its storage, with their default plan applied as the service-plans capability defines it and their picks applied after it, the current definitions. A storage file that does not exist SHALL give empty definitions, and the system SHALL NOT create the file or its directory before there is something to save. When the file cannot be read as a definitions document, startup SHALL fail with a failure that names the file and says what is wrong with it.

#### Scenario: No file yet
- **WHEN** the system starts with a storage for a file that does not exist
- **THEN** the current definitions are empty, and neither the file nor its directory has been created

#### Scenario: File that is no definitions document
- **GIVEN** a storage file that ends in the middle of a scenario
- **WHEN** the system starts with a storage for that file
- **THEN** startup fails, and the failure names the file and says what is wrong with it

#### Scenario: File of a newer format
- **GIVEN** a storage file with the format version 2
- **WHEN** the system starts with a storage for that file
- **THEN** startup fails, and the failure states the format version that was found and the versions that are read

#### Scenario: Stored definitions with a default plan
- **GIVEN** a storage file in which `Customers` is in dynamic mode, and whose default plan puts `Customers` into static mode
- **WHEN** the system starts with a storage for that file
- **THEN** `Customers` is in static mode in the current definitions, and the file is byte-identical

#### Scenario: Stored definitions with a default plan and a pick
- **GIVEN** a storage file whose default plan puts `Customers` into static mode with a delay of 250 ms, and beside it the record of a pick that gave `Customers` a delay of 500 ms
- **WHEN** the system starts with a storage for that file
- **THEN** `Customers` is in static mode with a delay of 500 ms in the current definitions, and the file of the document and the file of the record are byte-identical

### Requirement: Storage in memory
The system SHALL offer a storage that keeps definitions and picks in memory only and touches no file. It SHALL be the storage of a caller that names none. Definitions and picks in such a storage SHALL be gone when the process ends.

#### Scenario: No storage named
- **WHEN** the system starts without a storage being named, and a document that designates no default plan is imported
- **THEN** the current definitions are those of the document, and no file has been created

#### Scenario: Pick without a storage named
- **GIVEN** the system started without a storage being named, and a document that holds the service `Customers` was imported
- **WHEN** a delay of 500 ms is picked for `Customers`
- **THEN** `Customers` has a delay of 500 ms in the current definitions, and no file has been created
