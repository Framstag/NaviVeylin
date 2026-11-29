## ADDED Requirements

### Requirement: The profile's set of cases files is what the suite reads

The self-test SHALL read the cases files the profile names, and not one path it hard-wires. `LOOP_CASE_FILES` SHALL
hold the cases files repository-relative and space-separated, and the one value the suite has today SHALL be the
default an empty key reads, so a project that never sets it reads as it did. Each named file SHALL be sourced in the
order the value names it, with that file's own `loop_shell_cases` read immediately after its own source, and the rows
the files declare together SHALL be the suite's selection list.

The two readers the suite runs before it executes a case SHALL be handed the whole set. The row/body/arm comparison
SHALL compare one set of rows against the bodies and the arms every named file carries, so a row a second file declares
with a body of its own is neither a row without a body nor an arm without a row; a file that carries an arm table of
its own SHALL be part of that comparison as it already is. The declaration map SHALL be read from each named file, so
a case declared in the second file answers with the files its own body declares rather than `<undeclared>`, and a
`--files` selection over it names it. Where the set holds the one file the suite has today, `--list` and
`--case-files` SHALL print byte for byte what they printed before.

#### Scenario: A profile naming two cases files is accepted and both files' cases are visible

- **WHEN** a profile sets `LOOP_CASE_FILES` to two files, the first holding the one arm table and a row of its own and
  the second holding a row and a body of its own and no arm, and the suite is run with `--list` and with
  `--case-files`
- **THEN** both runs exit `0`, `--list` prints the row of each file, `--case-files` prints the second file's case
  against the file its body declares, no case reads back `<undeclared>`, and no row, body or arm is reported missing;
  a profile naming only the first file and a profile naming nothing print the same output byte for byte
- **Case**: `driver#aSecondCasesFileIsVisibleToBothStartUpReaders`
