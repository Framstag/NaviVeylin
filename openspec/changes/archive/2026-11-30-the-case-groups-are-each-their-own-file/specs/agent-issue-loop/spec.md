## ADDED Requirements

### Requirement: Every group of the suite's cases is a cases file of its own

The suite SHALL keep each group's case bodies in its own file under `tools/loop/tests/cases/`, one file per group, and
the profile's `LOOP_CASE_FILES` SHALL name every one of them. A group's file SHALL hold one body per row the index
hands that group, SHALL answer no row of its own, and SHALL leave no body of its group at the glue file's top level; no
file in the cases directory SHALL stand there unnamed by the profile.

#### Scenario: A group whose bodies are back in the glue file is refused

- **WHEN** one group's bodies are moved back into `tools/loop/tests/loop-cases.sh` while its own cases file keeps only
  its header
- **THEN** the case fails naming the group, the row count the index hands it and the body count its file holds, rather
  than reading the glue file as the group
- **Case**: `driver#everyGroupIsItsOwnCasesFile`

#### Scenario: The moved set answers the same ids in the same order, one body each

- **WHEN** the suite lists its cases over the tree this change writes and the driver prints the declared file set
- **THEN** the suite lists the base's 592 ids plus this change's guard and nothing else, every moved group's file answers
  one body per row the index hands that group, and the declared set and the arm table are the index's alone, so the
  suite's order is the index's whatever order the profile names the files in
- **Case**: `driver#everyGroupIsItsOwnCasesFile`, `driver#theCaseIndexIsItsOwnFile`

#### Scenario: A cases file is owed to the profile and to the gate

- **WHEN** the profile is read for the cases files the suite sources and for the gate a delta to one of them owes
- **THEN** `LOOP_CASE_FILES` names the glue file and the 21 group files, and a delta to any `tools/loop/tests/cases/*`
  path owes the suite's own step and the mutation set's check
- **Case**: `driver#everyGroupIsItsOwnCasesFile`, `gate#aPathACheckReadsOwesThatStepsCommandSet`

#### Scenario: A mutation record names the file its case now lives in

- **WHEN** the mutation set is checked over the tree the move wrote
- **THEN** every record applies to the file it names, including the records that quoted a line of the old cases file
  and now name the group's own
- **Case**: `mutation#everyDeclaredRecordApplies`
