## ADDED Requirements

### Requirement: A row's extent is bounded, and the grant to exceed it cannot outlive a split

A declared row's file count SHALL be measured and compared to a ceiling. A row over the ceiling SHALL fail the
structure check unless `architecture/baseline.tsv` carries a row-subject entry for its `(module, package)`. An
entry whose row measures at or below the ceiling SHALL be refused as stale, naming the entry and the row.

#### Scenario: A row over the ceiling

- **WHEN** a declared row's package holds more files than the ceiling
- **THEN** the structure check fails naming the row, its measured count and the ceiling
- **Case**: `ExtentRuleTest#aRowOverTheCeilingFails`

#### Scenario: A grant whose split has landed

- **WHEN** a row carrying a baseline entry has been split and now measures at or below the ceiling
- **THEN** the check fails naming the entry as stale, so the grant cannot hide a second blob
- **Case**: `StructureBaselineTest#aRowSubjectEntryGoesStaleWhenItsSplitLands`

### Requirement: An interface is a port

A Kotlin `interface` this project defines SHALL be declared in a `port` row. A `concept` or `feature` row that
declares one SHALL fail the structure check naming the file. A `fun interface` — a named function type, one
method — is not a port and MAY stay where it is. A `platform` or `shell` row is exempt where the interface is
the framework's own callback shape, and that exemption SHALL be the rule's, never a baseline entry.

#### Scenario: A concept row declares an interface

- **WHEN** a file under a row whose kind is `concept` declares a Kotlin interface
- **THEN** the structure check fails naming the file, because a seam another kind implements belongs in `port`
- **Case**: `InterfaceRuleTest#aConceptRowDeclaringAnInterfaceFails`

#### Scenario: The same interface under a port row

- **WHEN** that interface is declared under a row whose kind is `port`
- **THEN** the check passes, and the row's own declaration is the only record needed
- **Case**: `InterfaceRuleTest#aPortRowDeclaringTheSameInterfacePasses`

#### Scenario: A framework callback interface

- **WHEN** a `platform` row declares an interface whose shape the framework supplies
- **THEN** the check passes without a baseline entry
- **Case**: `InterfaceRuleTest#aPlatformRowDeclaringACallbackInterfacePasses`

#### Scenario: A `fun interface` under a concept row

- **WHEN** a concept row declares a `fun interface` — a named function type rather than a contract with several
  members
- **THEN** the check passes, because a concept owns the shape of the callback it calls
- **Case**: `InterfaceRuleTest#aFunInterfaceUnderAConceptRowPasses`