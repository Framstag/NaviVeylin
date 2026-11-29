## ADDED Requirements

### Requirement: The hunk→case map answers per changed path and per cases file

The `--from-git` narrowing of the self-test's file set SHALL be computed for each path of the delta that the
profile's set names as a cases file, and not for one path it hard-wires. Each such file's spans SHALL be read from
that file — the working tree's own text for a hunk that adds a line, the base's for a hunk that only deletes — and a
hunk SHALL be placed in the spans of the file its own row names and in no other file's, because a line number means
nothing without the file it counts in. The cases the leg owes SHALL be the union of the cases the cases files' hunks
fall in, held to the rows the profile's set declares, and the leg SHALL narrow only when that union is non-empty: a
hunk no case body holds SHALL keep the leg whole. A delta naming one cases file SHALL name it the way the one-file
suite named it, and a delta naming two or more cases files SHALL state that its hunks were read from those files.

#### Scenario: A hunk in each of two cases files selects both cases

- **WHEN** a profile names two cases files, the first holding a row and a body of its own and the second holding a row
  and a body of its own, and the delta against the base adds one line inside the body of each file and nothing else
- **THEN** the focused run exits `0`, runs exactly the case each file's hunk sits in and no other case, and states
  that the cases files' hunks name both of them
- **Case**: `driver#aHunkInEachOfTwoCasesFilesSelectsBothCases`

#### Scenario: The one-file tree names its case the way it did before

- **WHEN** a profile names the one cases file the suite has today and the delta adds one line inside one of its case
  bodies
- **THEN** the focused run exits `0`, runs that case and no other, and says `the case file's hunks name 1 case(s)`,
  the sentence the leg printed before the set could hold two
- **Case**: `driver#aHunkInACaseBodySelectsThatCaseOnly`

#### Scenario: A hunk no case body holds keeps the leg whole

- **WHEN** the delta adds one line to the shared helper both cases of the cases file call, and no other line
- **THEN** the focused run runs the whole declared set, because nothing says which cases reach that line
- **Case**: `driver#aHunkOutsideEveryCaseBodyOwesEveryCase`
