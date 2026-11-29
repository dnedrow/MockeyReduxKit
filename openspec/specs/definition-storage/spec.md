# definition-storage Specification

## Purpose

Defines how the package holds definitions and keeps them from one launch of an app to the next: the current definitions, replacing them with the definitions of an imported document, when a change is saved, the guarantees for the stored file, and loading at startup.

## Requirements

### Requirement: Current definitions
The system SHALL hold one set of current definitions and SHALL give them to a caller as a value that does not change afterwards. A caller that reads while the definitions are being replaced SHALL get either the definitions from before the replacement or the ones from after it, complete, and never a mix of both.

#### Scenario: A value that was read stays as it is
- **GIVEN** a caller has read the current definitions, which hold the service `Orders`
- **WHEN** a document that holds only the service `Customers` is imported
- **THEN** the value that the caller holds still has the service `Orders`, and a new read gives definitions whose only service is `Customers`

#### Scenario: Reading during a replacement
- **GIVEN** several tasks read the current definitions again and again
- **WHEN** a document is imported at the same time
- **THEN** every read gives the definitions from before the import or the definitions of the document, complete

### Requirement: Import replaces the current definitions
Importing a definitions document SHALL put the definitions of the document in the place of all current definitions. Nothing of the definitions from before the import SHALL remain, and every definition of the document SHALL keep the identifier that the document gives it.

#### Scenario: Import into empty definitions
- **GIVEN** the current definitions are empty
- **WHEN** a document with two services, a plan, and a twist configuration is imported
- **THEN** the current definitions are those of the document, with the same identifiers and in the same order

#### Scenario: Import over existing definitions
- **GIVEN** the current definitions hold the service `Orders` and the plan `All static`
- **WHEN** a document that holds only the service `Customers` is imported
- **THEN** the current definitions hold the service `Customers` and nothing else

#### Scenario: Same document twice
- **GIVEN** a document was imported
- **WHEN** the same document is imported again
- **THEN** the current definitions are the same as after the first import, with the same identifiers

### Requirement: A refused document changes nothing
When an imported document is refused, the import SHALL fail with the fault of the document. The current definitions and what the storage holds SHALL be as they were before the import.

#### Scenario: Document of a newer format
- **GIVEN** the current definitions hold the service `Orders`, and they are stored in a file
- **WHEN** a document with the format version 2 is imported
- **THEN** the import fails with a fault that states the format version, the current definitions still hold the service `Orders`, and the file is byte-identical

### Requirement: A change is saved before it is acknowledged
An import SHALL report success only after the storage holds the new definitions. When the storage cannot store them, the import SHALL fail with an explanation, and the current definitions SHALL be as they were before the import.

#### Scenario: Acknowledged import is in the file
- **GIVEN** a storage that keeps a file
- **WHEN** an import reports success
- **THEN** the file already holds the definitions of the imported document

#### Scenario: The directory of the file does not exist yet
- **GIVEN** a storage that keeps a file in a directory that does not exist
- **WHEN** a document is imported
- **THEN** the directory and the file exist, and the file holds the definitions of the document

#### Scenario: Failed save is not applied
- **GIVEN** a storage that cannot be written to, and current definitions that hold only the service `Orders`
- **WHEN** a document that holds only the service `Customers` is imported
- **THEN** the import fails with an explanation, and the current definitions still hold only the service `Orders`

### Requirement: Imports take effect one at a time
The system SHALL apply imports one after the other. After imports that were requested at the same time, the current definitions SHALL be those of one of the imported documents, complete, and the storage SHALL hold the same definitions.

#### Scenario: Two imports at the same time
- **WHEN** two different documents are imported at the same time
- **THEN** the current definitions are those of one of the two documents, and the storage holds those same definitions

### Requirement: Definitions survive a relaunch
With a storage that keeps a file, the definitions that were current when an app ended SHALL be the current definitions when the app starts again with the same file.

#### Scenario: Start after an import
- **GIVEN** a document was imported with a storage that keeps a file
- **WHEN** the app starts again with a storage for the same file
- **THEN** the current definitions equal those of the document, with the same identifiers and in the same order

### Requirement: The stored file is a definitions document
The file of a storage SHALL be one definitions document, as the definitions-document capability defines it. The file SHALL hold nothing but that document.

#### Scenario: Reading the file as a document
- **GIVEN** a document was imported with a storage that keeps a file
- **WHEN** the file is read as a definitions document
- **THEN** the definitions that were read equal the current definitions

### Requirement: No partially written file
A reader of the storage file SHALL never see a partially written document, including when the app is ended while the definitions are being saved. After such an end, the file SHALL hold either the complete document from before the save or the complete document from after it.

#### Scenario: App ended during a save
- **GIVEN** a storage that keeps a file with the definitions of an earlier import
- **WHEN** the app is ended while an import is being saved, and the app starts again
- **THEN** the file is a complete definitions document, and the current definitions are either those from before the import or those of the imported document

### Requirement: Unchanged definitions leave the file unchanged
Saving definitions that equal the ones in the file SHALL leave the file byte-identical.

#### Scenario: Same document imported twice
- **GIVEN** a document was imported with a storage that keeps a file
- **WHEN** the same document is imported again
- **THEN** the file is byte-identical to the file after the first import

### Requirement: Loading at startup
At startup the system SHALL make the definitions of its storage the current definitions. A storage file that does not exist SHALL give empty definitions, and the system SHALL NOT create the file or its directory before there is something to save. When the file cannot be read as a definitions document, startup SHALL fail with a failure that names the file and says what is wrong with it.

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

### Requirement: Storage in memory
The system SHALL offer a storage that keeps definitions in memory only and touches no file. It SHALL be the storage of a caller that names none. Definitions in such a storage SHALL be gone when the process ends.

#### Scenario: No storage named
- **WHEN** the system starts without a storage being named, and a document is imported
- **THEN** the current definitions are those of the document, and no file has been created

### Requirement: Replaceable storage
A caller SHALL be able to supply a storage of its own in the place of the ones that the system offers. The system SHALL take the definitions that this storage gives it at startup as the current definitions, and it SHALL give the storage the complete new definitions for every import that succeeds.

#### Scenario: Storage of the caller
- **GIVEN** the system was started with a storage that the caller supplied, which gave the service `Orders` at startup
- **WHEN** a document that holds only the service `Customers` is imported
- **THEN** the current definitions held the service `Orders` before the import, and the storage has been given definitions whose only service is `Customers`
