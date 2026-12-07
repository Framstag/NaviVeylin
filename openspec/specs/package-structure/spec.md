# package-structure Specification

## Purpose

The main sources of `:app`, `:auto` and `:core` are checked against one machine-readable declaration of
their packages, so that a package the declaration does not claim fails the check instead of passing
unnoticed.

## Requirements

### Requirement: A package is claimed by exactly one declaration row

Two declaration rows SHALL NOT claim the same package, and the check SHALL fail and name both rows.

#### Scenario: A package claimed by two kinds

- **WHEN** two declaration rows claim the same package
- **THEN** the structure check fails and names both rows
- **Case**: `StructureDeclarationTest#structureCheckFailsOnDuplicateRow`

### Requirement: The declaration is read, and a row the tree lacks is reported

The declaration SHALL be read from `architecture/structure.tsv`, and a row naming a package that no main
source of `:app`, `:auto` or `:core` sits in SHALL fail the check, naming that row by its line and its
package.

#### Scenario: A declaration row naming a package the tree no longer has

- **WHEN** a declaration row names a package with no file under it
- **THEN** the structure check fails and names that row
- **Case**: `StructureDeclarationTest#structureCheckFailsOnRowWithoutPackage`

### Requirement: An undeclared package fails by default

A main source file of `:app`, `:auto` or `:core` in a package no declaration row claims SHALL fail the
structure check, so that adding structure requires declaring it rather than writing a new rule. The check
SHALL NOT pass a package merely because no rule mentions it.

#### Scenario: An unclassified file is a violation

- **WHEN** a main source file sits in a package that no declaration row claims
- **THEN** the structure check fails and names that file and its package
- **Case**: `StructureDeclarationTest#structureCheckFailsOnUndeclaredPackage`

#### Scenario: A new package appears without a declaration

- **WHEN** a package is added to any of the three modules and no declaration row claims it
- **THEN** the structure check fails naming the package, and passes once a row claims it
- **Case**: `StructureDeclarationTest#defaultDenyFailsForANewPackage`

### Requirement: A source file belongs to exactly one kind

Every main source file of `:app`, `:auto` and `:core` SHALL belong to exactly one of five kinds:
`concept`, `port`, `feature/<name>`, `platform/<name>` or `shell`. A file that belongs to no kind, or a
kind declaration that claims the same package twice, SHALL be reported as a structure violation.

#### Scenario: An unclassified file is a violation

- **WHEN** a main source file sits in a package that no declaration row claims
- **THEN** the structure check fails and names that file and its package
- **Case**: `StructureDeclarationTest#structureCheckFailsOnUndeclaredPackage`

#### Scenario: A package claimed by two kinds

- **WHEN** two declaration rows claim the same package
- **THEN** the structure check fails and names both rows
- **Case**: `StructureDeclarationTest#structureCheckFailsOnDuplicateRow`

### Requirement: The structure declaration is the single machine-readable description

The structure SHALL be declared in one file, `architecture/structure.tsv`, holding one row per package
with its kind, its feature name where it has one, and the kinds and features it may import. No second
machine-readable copy of the structure SHALL exist, and a documentation section that states the
structure SHALL route to the declaration instead of restating it.

#### Scenario: The declaration is the only machine-readable copy

- **WHEN** the project's documentation is searched for the package structure
- **THEN** the guideline section names the declaration file and does not enumerate packages itself
- **Case**: `StructureDocumentationTest#docNamesDeclarationAndListsNoPackages`

#### Scenario: A declaration row naming a package the tree no longer has

- **WHEN** a declaration row names a package with no file under it
- **THEN** the structure check fails and names that row
- **Case**: `StructureDeclarationTest#structureCheckFailsOnRowWithoutPackage`

### Requirement: concept is self-contained

A file in `concept` SHALL NOT import any other `com.naviveylin` package, and SHALL NOT import
`android.*` or `androidx.*`. A concept holds what things are made of — geometry, units, time,
manoeuvre and route vocabulary — and depends on nothing of ours.

#### Scenario: A concept file importing another kind

- **WHEN** a `concept` file imports a `port`, `feature`, `platform` or `shell` package
- **THEN** the structure check fails naming the file, the import and the concept's "imports nothing" row
- **Case**: `ConceptRuleTest#conceptImportsNothingOfOurs`

#### Scenario: A concept file importing the Android framework

- **WHEN** a `concept` file imports `android.graphics.Canvas`
- **THEN** the structure check fails naming that import
- **Case**: `ConceptRuleTest#conceptImportsNoAndroidType`

### Requirement: port holds abstraction only

A file in `port` SHALL declare an interface or a type used by one, SHALL NOT import any
`com.naviveylin` package other than `concept`, and SHALL NOT import `android.*` or `androidx.*`. A port
is the OS or hardware abstracted, so it cannot name the framework it abstracts.

#### Scenario: A port carrying an Android type

- **WHEN** a `port` file imports `android.content.Context`
- **THEN** the structure check fails naming the file and that import
- **Case**: `PortRuleTest#portImportsNoAndroidType`

#### Scenario: A port reaching into a feature

- **WHEN** a `port` file imports a `feature/<name>` package
- **THEN** the structure check fails naming both
- **Case**: `PortRuleTest#portImportsOnlyConcept`

### Requirement: features are mutually disjunct

A file in `feature/<name>` SHALL NOT import `feature/<other>`. A feature MAY import `concept` and
`port` only. Two features communicate through `shell`, which is the only place that knows several of
them at once.

#### Scenario: One feature importing another

- **WHEN** a `feature/navigation` file imports a `feature/route` package
- **THEN** the structure check fails naming the file, the imported feature and the disjunction rule
- **Case**: `FeatureRuleTest#featureDisjunctionViolationNamesTheImport`

#### Scenario: A feature importing shell

- **WHEN** a `feature/<name>` file imports a `shell` package
- **THEN** the structure check fails, because a feature does not reach upward
- **Case**: `FeatureRuleTest#featureImportingShellFails`

### Requirement: a feature is Android-free

No file in `feature/<name>` SHALL import `android.*` or `androidx.*`. Everything a feature needs from
the platform SHALL arrive through a `port`, so that a feature is testable without the Android runtime.

#### Scenario: A feature file importing the Android framework

- **WHEN** a `feature/<name>` file imports `android.content.Context`
- **THEN** the structure check fails naming the file, the import and the feature's purity rule
- **Case**: `FeatureRuleTest#featurePurityViolationNamesTheImport`

#### Scenario: A feature reaching a port instead

- **WHEN** a `feature/<name>` file imports a `port` interface and implements no platform type
- **THEN** the structure check passes
- **Case**: `FeatureRuleTest#featureImportingPortPasses`

### Requirement: a platform package mirrors a feature

A file in `platform/<name>` SHALL import `feature/<name>`, and SHALL NOT import `platform/<other>`. A
platform package holds everything bound to a framework or the OS for that feature — its storage, its
services and every composable and ViewModel it shows.

#### Scenario: A platform package serving another feature's UI

- **WHEN** a `platform/search` file imports a `platform/map` package
- **THEN** the structure check fails, because hosting belongs to `shell`
- **Case**: `PlatformRuleTest#platformImportingSiblingPlatformFails`

#### Scenario: A platform package with no matching feature

- **WHEN** a declaration row names `platform/<name>` and no `feature/<name>` exists
- **THEN** the structure check fails naming the missing feature
- **Case**: `PlatformRuleTest#platformWithoutFeatureFails`

### Requirement: shell is the only kind that hosts several features

`shell` SHALL be the only kind permitted to import more than one `feature/<name>` and more than one
`platform/<name>`. A file that assembles several features on one screen, wires the process, starts an
activity, declares the navigation graph or selects a port implementation SHALL belong to `shell`.

#### Scenario: A screen assembling several features

- **WHEN** a file imports six `feature/<name>` packages to compose one screen
- **THEN** the structure check requires it to be declared under `shell` and passes
- **Case**: `ShellRuleTest#shellMayHostSeveralFeatures`

#### Scenario: A feature composing several features

- **WHEN** a file declaring two `feature/<name>` imports is declared under `feature/`
- **THEN** the structure check fails, because only `shell` may host
- **Case**: `ShellRuleTest#featureHostingTwoFeaturesFails`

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
