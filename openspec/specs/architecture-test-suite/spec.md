# architecture-test-suite Specification

## Purpose
The package-structure rules are enforced by an automated check that runs with the ordinary test task, so
a violation is a red test naming the file and the rule rather than a review finding, and a structure
declared once stays true as the tree changes.

## Requirements

### Requirement: The structure rules run as a unit test

The structure rules SHALL be verified by an automated check that runs as part of the project's unit-test
task on the JVM, with no Android device, no emulator, no native build and no application build required.
A run of the check alone SHALL complete without compiling the app.

#### Scenario: The check runs without a device or an app build

- **WHEN** the structure check is invoked on a clean checkout with no Android device attached
- **THEN** it completes and reports a verdict
- **Case**: `StructureScopeTest#suiteRunsWithoutDeviceOrAppBuild`

#### Scenario: A violation fails the check

- **WHEN** a source file violates one of the declared rules
- **THEN** the check reports failure and the project's test task fails
- **Case**: `GateSuiteListTest#gateFailsAtStructureCheck`

### Requirement: The check reads every source set of the three modules

The check SHALL evaluate the main and the test source files of `:app`, `:auto` and `:core`, including
files that belong to no compiled artifact reachable from a test classpath. A violation in a test source
SHALL be reported like a violation in a main source.

#### Scenario: A violation in a test source

- **WHEN** a file under `:app`'s test sources violates a declared rule
- **THEN** the check fails naming that file
- **Case**: `StructureScopeTest#violationInTestSourceIsReported`

#### Scenario: An application module is covered

- **WHEN** a file in `:app`, which is an application module and not a library, violates a declared rule
- **THEN** the check fails naming that file
- **Case**: `StructureScopeTest#violationInTheAppModuleIsReported`

### Requirement: A violation names the file, the import and the rule

Every reported violation SHALL name the offending file, the import or declaration that breaks the rule,
the kind the file is declared as, and the declaration row or rule the violation contradicts. A report
that names a rule without the file, or a file without the rule, SHALL be treated as a defect in the
check.

#### Scenario: A disjunction violation is named completely

- **WHEN** a `feature/navigation` file imports a `feature/route` package
- **THEN** the report names the file, the imported package, the file's declared kind and the disjunction rule
- **Case**: `FeatureRuleTest#violationNamesFileImportAndRule`

### Requirement: The baseline is shrink-only

Files that do not yet satisfy a rule SHALL be exempted through a named baseline entry that records the
file and the change that will move it. A baseline entry whose file no longer violates the rule it is
exempted from SHALL fail the check, so the baseline can only shrink and never becomes a record of
accepted structure.

#### Scenario: A stale exemption fails

- **WHEN** a file listed in the baseline no longer violates the rule it was exempted from
- **THEN** the check fails naming that entry, and passes once the entry is removed
- **Case**: `StructureBaselineTest#staleExemptionFails`

#### Scenario: An exemption without an owning change

- **WHEN** a baseline entry names no change that will remove it
- **THEN** the check fails naming that entry
- **Case**: `StructureBaselineTest#exemptionWithoutChangeFails`

### Requirement: A green run reports what it verified

A passing run SHALL report the number of declaration rows read, the number of source files classified,
the number of exemptions still outstanding and the number of rules evaluated, so that a run which
verified nothing cannot pass silently. The classified file count SHALL be read from the source set the
check classifies, never written into the case as a literal of the tree's current size.

#### Scenario: The figures are reported

- **WHEN** the check passes
- **THEN** its output states the declaration row count, the classified file count, the outstanding
  exemption count and the rule count, with the classified count equal to the number of source files
  the check's source set holds rather than to a number the case carries
- **Case**: `StructureReportTest#greenRunPrintsFigures`

#### Scenario: The classified count is derived, not pinned

- **WHEN** the case that checks the green run's figures is read
- **THEN** it compares the classified file count against the source set the check classifies and carries
  no numeric literal of the tree's size against that count and none in the summary it expects
- **Case**: `StructureReportTest#theClassifiedFileCountIsNotPinnedToTheTree`

#### Scenario: An empty declaration cannot pass

- **WHEN** the declaration holds no rows while source files exist
- **THEN** the check fails rather than reporting zero violations
- **Case**: `StructureDeclarationTest#emptyDeclarationFails`

### Requirement: The check is part of a gate run

The structure check SHALL be part of the project's verification gate, so that a change cannot reach the
main branch with a structure violation, and the gate's record SHALL name it among the suites it ran.

#### Scenario: The gate names the check

- **WHEN** a gate run is recorded
- **THEN** the structure check appears among the suites the run covered
- **Case**: `GateSuiteListTest#gateSuiteListIncludesArchitecture`

#### Scenario: The gate fails on a violation

- **WHEN** a branch carries a structure violation
- **THEN** the gate run fails at the structure check
- **Case**: `GateSuiteListTest#gateFailsAtStructureCheck`

### Requirement: Running a module's tests runs the structure check

Every unit-test task of `:app`, `:auto` and `:core` SHALL run the structure check first, so that a focused
test run cannot succeed on a tree that violates a structure rule. A module's test task SHALL NOT be able
to report success in an invocation where the structure check did not run.

#### Scenario: A focused test run on a violating tree fails

- **WHEN** a contributor runs one test class of `:app` on a tree that violates the disjunction rule
- **THEN** the invocation fails at the structure check and the test class never reports a pass
- **Case**: `StructureHookTest#focusedTestRunOnViolatingTreeFails`

#### Scenario: A satisfying tree runs its tests normally

- **WHEN** the tree satisfies every rule and one test class of `:core` is run
- **THEN** the structure check passes and that test class's own result stands
- **Case**: `StructureHookTest#satisfyingTreeRunsTestsNormally`

### Requirement: The baseline is the only exemption

The check SHALL NOT honour a suppression annotation, a comment directive or any per-file opt-out in the
checked source. The named baseline SHALL be the only way to exempt a file, so that every exemption is
enumerable in one place and carries the change that removes it.

#### Scenario: An in-code suppression does not exempt

- **WHEN** a source file carries a suppression annotation naming the structure check and violates a rule
- **THEN** the violation is still reported
- **Case**: `StructureBaselineTest#suppressionAnnotationDoesNotExempt`

#### Scenario: A baselined file is counted, not reported

- **WHEN** a file is exempted through the baseline
- **THEN** it is not reported as a violation and it appears in the outstanding-exemption count
- **Case**: `StructureBaselineTest#baselinedFileIsCountedNotReported`

### Requirement: The check fails closed

When the structure declaration is missing, unreadable, unparsable, or holds no rows while source files
exist, the check SHALL fail. A check that cannot determine the structure SHALL NOT report a pass.

#### Scenario: The declaration is deleted

- **WHEN** the declaration file is removed from the tree
- **THEN** the check fails naming the missing file rather than reporting no violations
- **Case**: `StructureDeclarationTest#missingDeclarationFails`

#### Scenario: The declaration is unparsable

- **WHEN** a declaration row carries a kind that is not one of the five
- **THEN** the check fails naming that row
- **Case**: `StructureDeclarationTest#unknownKindFails`

### Requirement: A change that edits a baselined file migrates it

A change that edits a file the baseline names SHALL either migrate that file in the same change or state in its
proposal why it does not, and the baseline entry keeps its owner until it does. The rule is judged by review: the
diff's baselined files are read against the proposal's statement, because a working-tree run has no base ref to
diff against and the diff against the base is what a reviewer already reads.

#### Scenario: A change that edits a baselined file migrates it

- **WHEN** a change's diff touches a file that `architecture/baseline.tsv` names
- **THEN** the change moves that file to the package the entry's rule requires, deletes the entry, and runs the
  forced suite
- **Case**: none — a review convention: no automated case can read the base ref a working-tree run lacks

#### Scenario: A change that leaves a baselined file in place names why

- **WHEN** a change's diff touches a baselined file and the change does not move it
- **THEN** the proposal states the reason and names the change that still owns the entry, so the debt keeps a
  reader
- **Case**: none — a review convention: the statement is the proposal's own text, read by the reviewer

### Requirement: The maintainability budget is measured per function

The architecture suite SHALL carry the `kotlin:S3776` budget the analysis reports as one case that measures
each reported function of each reported file against the allowance the analysis names, and SHALL fail naming the
file, the function, the measured value and the allowance while any is over it. The case counts the tree's own
budget, not the analyzer's number: a function under its allowance is not proven clear of the rule. The allowances
SHALL name the analysis, its timestamp and revision.

#### Scenario: A function over its allowance fails the case

- **WHEN** a named function measures over its allowance in the tree
- **THEN** the case fails, naming the file, the function, the measured value and the allowance, and it passes only
  once every named function is at or under its allowance
- **Case**: `SonarComplexityTest#theSevenReportedFunctionsAreUnderTheirAllowance`
