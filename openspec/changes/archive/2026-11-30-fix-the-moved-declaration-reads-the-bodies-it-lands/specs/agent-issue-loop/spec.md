## MODIFIED Requirements

### Requirement: Moving part of the cases file is a stream, not a reading

The engine SHALL carry `tools/loop/tests/split-cases.sh`, which moves a named group of cases out of the cases file
into `tools/loop/tests/cases/<group>.sh` without any process holding the cases file as text: one `awk` pass SHALL
write each selected block to its group file and every other line to the remainder, the moved rows SHALL leave the
declared set of `tools/loop/tests/loop-case-index.sh` while their dispatch arms stay, and the new files SHALL be
appended to `LOOP_CASE_FILES` after the cases file. Each group file's `loop_shell_cases` SHALL be generated from that
file's own `case_<group>_<Name>() {` bodies, in file order, and the moved rows SHALL leave the index's declared set from
that same reading of the landed files rather than from a log the pass kept beside the text. The tool SHALL assert that
the set of case ids across every file the profile names is the same before and after the move, that no id answers from
more than one file, and that each moved id answers from the file it was moved to; it SHALL also read back the declared
set each group file it wrote carries and refuse the move unless the rows that file's own `loop_shell_cases` prints are
exactly the ids of the bodies the file holds. A failed assertion SHALL restore the files the run wrote and exit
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

#### Scenario: A body that lands without its row is refused, not declared away

- **WHEN** the tool is run on a tree whose cases file holds a body that closes on the line carrying its last statement
  (`  :; }`), so the pass never sees the body end and writes the following group's bodies into the same group file, and
  the group whose file received them is moved
- **THEN** the rows the written file's own `loop_shell_cases` prints are not the ids its bodies carry, the tool refuses
  the move with a line naming the file, its declared rows and the ids it holds, restores the cases file, the index, the
  profile and removes the group file it wrote, and exits non-zero — where the base accepted the move and reported
  `moved 1 case(s)` for a file holding three bodies and declaring one
- **Case**: `driver#theCasesMoveWithoutARead`
