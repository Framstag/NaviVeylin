## ADDED Requirements

### Requirement: The suite's two largest case groups live in their own cases files

The self-test's `run#` and `report#` cases SHALL live in `tools/loop/tests/cases/run.sh` and
`tools/loop/tests/cases/report.sh`, named by the profile's `LOOP_CASE_FILES` beside the file that keeps the other
groups, in the order the suite sources them.

#### Scenario: The two groups' ids are declared by their own files and still selectable

- **WHEN** the suite is asked for `--list` and for `--case-files`, and each moved cases file's own `loop_shell_cases`
  is read in a shell of its own
- **THEN** the profile names the three files in source order, each moved file answers with its own group's rows and no
  row of another, every row the index declares for that group is one of them, no case reads back `<undeclared>`, and
  `--list` opens with `state#initAndShowRoundTrips` and lists a row of each moved group
- **Case**: `driver#theMovedGroupsLiveInTheirOwnFiles`
