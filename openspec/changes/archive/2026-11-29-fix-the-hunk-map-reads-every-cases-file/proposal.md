# Fix: the hunk→case map reads every cases file the delta names

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

The `--from-git` narrowing bound one hard-wired cases path. Measured against the tree at
`dbe8cc1dd7d42f2ec86ac4c24c368595cb47b4e4`:

- `tools/loop/tests/loop-selftest.sh:665` bound `case_file=tools/loop/tests/loop-cases.sh`, `case_spans` was read from
  that one file (`:668`) and the delta's hunks were taken from it alone (`git diff -U0 "$from_git" -- "$case_file"`),
  so a hunk that lands in a body the split (#1103) put in `tools/loop/tests/cases/` was outside every span the map
  read: `narrow_cases` came back empty, `from_git_narrowed` stayed `0`, and the focused run degraded to "no case owns
  this path" instead of the case the hunk sits in.
- The narrowing was all-or-nothing over the one file, so the two-file shape the split depends on had no answer at
  all: one file's hunks could narrow, two files' could only widen back to the whole set.
- The union of the two files' rows is what the profile names (`LOOP_CASE_FILES`, issue #1122) and what both start-up
  readers already read as one set — the map was the one reader still holding a literal path.

Root cause, one sentence: the hunk→case map was computed for one hard-wired cases file instead of per changed path in
the delta, so a delta that lands in a second cases file narrows to nothing.

The red case, with the map pinned to the one file (`tools/loop/tests/loop-mutations.sh --only 1123.1`,
`evidence/red-on-one-file-map.log`, `evidence/red-on-one-file-map.xml`, 2026-11-29T09:09:54Z):

```
$ bash tools/loop/tests/loop-mutations.sh --only 1123.1
RED    1123.1  driver#aHunkInEachOfTwoCasesFilesSelectsBothCases   (the hunk→case map reading every cases file the delta names rather than pinning the set to the one file (issue #1123))
restore 1123.1 driver#aHunkInEachOfTwoCasesFilesSelectsBothCases green again
```

and with the whole change in the tree (`evidence/green-on-change.log`):

```
$ tools/loop/tests/loop-selftest.sh --case driver#aHunkInEachOfTwoCasesFilesSelectsBothCases
PASS driver#aHunkInEachOfTwoCasesFilesSelectsBothCases
```

## What changes

1. **The map is read per path.** `tools/loop/tests/loop-selftest.sh` keeps the set's repository-relative paths beside
   the absolute ones (`case_rels`, `:504-509`) and takes the files of the delta that belong to it (`narrow_files`),
   not one constant.
2. **Each file's spans are its own, each file's hunks are its own.** One hunk row per hunk of every changed cases file,
   each carrying the path it came from; the lookup places a hunk in the spans of the file its row names and in no
   other, because a line number means nothing without the file it counts in. The hunk rows of two files are kept apart
   by their own newline: a command substitution drops its output's last one, and the row it ran into was the defect
   the first run of the new case found.
3. **The leg is the union, and it says so.** `narrow_cases` is the union of the cases the files' hunks fall in, filtered
   by the declared rows; the leg is narrowed only when that union is non-empty, so a hunk outside every body still
   keeps the leg whole. One file prints the sentence it printed before ("the case file's hunks"), two or more say
   "the cases files' hunks" and name the count.

## What this does not touch

- The two start-up readers (the row/body/arm comparison and the `# files:` declaration map, issue #1122) are unchanged.
- No body moves: how a case is declared and where it lives are the split's own change (#1103).
- `--case`, `--group` and a `--files` selection over the one file the suite has today read as they did, and the
  one-file tree prints byte for byte what it printed before (`driver#aHunkInACaseBodySelectsThatCaseOnly`).
