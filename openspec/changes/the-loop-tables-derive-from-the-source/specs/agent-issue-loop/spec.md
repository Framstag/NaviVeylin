# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: The engine's declarations are derived from its sources

Each engine declaration the suite checks — the functions a file owns, the order the entry sources its siblings in, the event kinds it emits, the names two files share, and a phase's owner — SHALL be computed from the engine sources at check time. A change that moves a function, adds a phase or reads a name across files SHALL NOT edit a declaration to match it.

#### Scenario: Owners are derived from function definitions

- **WHEN** a top-level function is added to an engine file
- **THEN** the derived owners name that function under that file without any declaration edit
- **Case**: `driver#theOwnersAreDerivedFromTheFunctions`

#### Scenario: A duplicate owner is refused

- **WHEN** two engine files define the same top-level function
- **THEN** the check fails naming the function and both files
- **Case**: `driver#anOwnedFunctionIsDerivedFromItsDefinition`

#### Scenario: Source order is derived from the entry

- **WHEN** the entry sources a sibling in a new position
- **THEN** the derived order names the new position and no table edit is owed
- **Case**: `driver#theSourceOrderIsDerivedFromTheEntry`

#### Scenario: Shared names are derived from their assignments

- **WHEN** a top-level name gains or loses a reader in another engine file
- **THEN** the derived shared set changes and no row is edited
- **Case**: `driver#theSharedNamesAreDerivedFromTheirAssignments`

#### Scenario: Kinds and phase owners are derived from their sites

- **WHEN** an engine file emits a new event kind or the entry reports a new phase
- **THEN** the derived vocabulary names the emitting file and the phase owner
- **Case**: `driver#theEmittedKindsAndPhasesAreDerived`

### Requirement: No checked-in copy of the derived facts exists

The facts the check derives SHALL NOT also be stored in a committed declaration table. A table that still carries a derived column SHALL fail the suite, so the two copies cannot drift apart again.

#### Scenario: A hand-copied declaration is refused

- **WHEN** a committed table carries an owner, order, kind or shared-name copy of the source
- **THEN** the suite fails naming the table and the column
- **Case**: `driver#noDeclarationTableIsCheckedIn`

#### Scenario: The derived output is not committed

- **WHEN** the engine is checked out clean
- **THEN** no tracked file holds the derived owner, order, kind or shared-name set
- **Case**: `driver#theDerivedViewLeavesNoFile`
