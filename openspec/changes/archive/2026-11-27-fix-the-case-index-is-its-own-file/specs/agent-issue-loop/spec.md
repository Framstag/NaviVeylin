## ADDED Requirements

### Requirement: The suite's declared set and its dispatch table are their own file

The suite SHALL keep the two regions a case-adding change must read — the declared set `LOOP_SHELL_CASES` and the
dispatch table `loop_run_shell_case()` — in their own file, sourced exactly once from the top of the cases file, and
neither region SHALL be defined in the cases file. The declared set SHALL keep the ids and the order it has, ending
with the row a change adds, and the dispatcher SHALL keep one arm per row, including the arms for the core's cases.

#### Scenario: A cases file that still holds the index is refused

- **WHEN** the suite's case index file is absent and the declared set and the dispatch table are still at the top level
  of `tools/loop/tests/loop-cases.sh`
- **THEN** the case fails naming the index path and saying the declared set and the arm table are still in the cases
  file, rather than reading the cases file as the index
- **Case**: `driver#theCaseIndexIsItsOwnFile`

#### Scenario: The moved set answers the same ids in the same order, one arm each

- **WHEN** the suite lists its cases over the tree this change writes
- **THEN** the declared set's first row is `state#initAndShowRoundTrips` and its last is the row the change added, the
  dispatcher carries one arm for each of those two rows in the index file, and neither region appears at the cases
  file's top level
- **Case**: `driver#theCaseIndexIsItsOwnFile`

#### Scenario: A delta to the index owes the whole suite, and a bound

- **WHEN** the suite reads the core files it owes everything for, and the layout table it bounds
- **THEN** `loop_case_core_files` names the index and `tools/loop/layout.tsv` carries a positive bound for it
- **Case**: `driver#theCaseIndexIsItsOwnFile`
