## ADDED Requirements

### Requirement: Moving part of the cases file is a stream, not a reading

The engine SHALL carry `tools/loop/tests/split-cases.sh`, which moves a named group of cases out of the cases file
into `tools/loop/tests/cases/<group>.sh` without any process holding the cases file as text: one `awk` pass SHALL
write each selected block to its group file and every other line to the remainder, the moved rows SHALL leave the
declared set of `tools/loop/tests/loop-case-index.sh` while their dispatch arms stay, and the new files SHALL be
appended to `LOOP_CASE_FILES` after the cases file. The tool SHALL assert that the set of case ids across every file
the profile names is the same before and after the move, that no id answers from more than one file, and that each
moved id answers from the file it was moved to; a failed assertion SHALL restore the files the run wrote and exit
non-zero. A second run on a tree the tool has already split SHALL write nothing and report `nothing to do`. The new
file SHALL be bounded in `tools/loop/layout.tsv`.

#### Scenario: A group moves out of the cases file and the id set survives

- **WHEN** the tool is run on a tree whose cases file declares three groups, once for one group and then with
  `--all-but <group>`, and then a third time for a group it has already moved
- **THEN** each named group's bodies stand in `tools/loop/tests/cases/<group>.sh` and no longer in the cases file, the
  moved rows are gone from the index's declared set while their arms remain, `--list` and `--case-files` name the same
  files, the set of case ids is identical before and after, the group `--all-but` was told to keep stays where it was,
  the third run prints `nothing to do` and leaves all four files byte-identical, and a group the tree does not declare
  is refused instead of silently doing nothing
- **Case**: `driver#theCasesMoveWithoutARead`
