# Tasks — #1123, the hunk→case map reads every cases file the delta names

## 1. The map is read per changed path (`tools/loop/tests/loop-selftest.sh`)

- [x] 1.1 the set's repository-relative paths are kept beside its absolute ones — `case_rels` appended with
      `case_paths` in the profile's own order (`:504-509`). Verification: the new case's profile names two files and
      the narrowed leg names cases from both, which is impossible if only the first path is in the set.
- [x] 1.2 the files the narrowing reads are the delta's paths that the set names (`narrow_files`), taken from
      `only_files` instead of the one literal `case_file` (`:665-673`). Verification: the new case's own line states
      `(files: tools/loop/tests/cases/second.sh tools/loop/tests/loop-cases.sh)` and narrows to the two cases.
- [x] 1.3 one hunk row per hunk of **each** such file, carrying its path as the row's first field, and the rows of two
      files kept apart by their own newline; a file the delta carries no hunk in contributes nothing (`:693-709`).
      Verification: the standalone run of the block over the two-file fixture narrowed to `stub#one` before the
      newline fix and to both cases after it (`proposal.md`, "What changes", 2).
- [x] 1.4 the spans are read per file — the working tree's behind `W`, the base's behind `B` — and a hunk is placed
      only in the spans of the file its row names (`k = rev SUBSEP $1`), with the name kept only when the hunk's whole
      range sits inside one span (`:710-733`). Verification: `driver#aHunkInEachOfTwoCasesFilesSelectsBothCases` —
      two files, the same line numbers in neither, and both cases named.
- [x] 1.5 the union is held to the declared rows and the leg narrows only when it is non-empty; a hunk outside every
      body keeps the leg whole (`:734-743`). Verification: `driver#aHunkOutsideEveryCaseBodyOwesEveryCase` runs the
      whole declared set.
- [x] 1.6 the narrowed leg's own sentence: one file prints `the case file's hunks`, two or more print
      `the cases files' hunks` with the count (`:1027-1039`). Verification: the new case asserts
      `the cases files' hunks name 2 case(s)`, and `driver#aHunkInACaseBodySelectsThatCaseOnly` keeps asserting
      `the case file's hunks name 1 case(s): stub#ownsGate`.

## 2. The guard the item names (`tools/loop/tests/loop-cases.sh`)

- [x] 2.1 `driver#aHunkInEachOfTwoCasesFilesSelectsBothCases` is written, listed in `LOOP_SHELL_CASES` and dispatched
      in `loop_run_shell_case`, its first-line `# files:` naming the two cases files, the driver and `tools/loop/`.
      Verification: the case passes on the change (`evidence/green-on-change.log`,
      `evidence/green-on-change.xml`) and `driver#everyCaseDeclaresTheFilesItCanReach` accepts its declaration.
- [x] 2.2 the fixture is the shape the split needs: a nested suite whose profile names two cases files, each holding a
      row and a body of its own, a base commit, and a delta that adds one line inside each body. Verification:
      `driver#aHunkInEachOfTwoCasesFilesSelectsBothCases` — it fails if either file's hunk is not placed in its own
      file's spans.
- [x] 2.3 the red half: with the map pinned to the one file, the case fails on the reason the item gives
      (`evidence/red-on-one-file-map.log`, `evidence/red-on-one-file-map.xml`), and it passes with the change.
      Verification: `bash tools/loop/tests/loop-mutations.sh --only 1123.1` — red, restore, green again.
- [x] 2.4 the neighbours stay green: `driver#aFileFilterRunsOnlyTheCasesTheDeltaOwns`,
      `driver#anEmptyDeltaIsStatedWhenTheCallerAllowsIt`, `driver#aHunkInACaseBodySelectsThatCaseOnly`,
      `driver#aHunkOutsideEveryCaseBodyOwesEveryCase` and `driver#aSecondCasesFileIsVisibleToBothStartUpReaders`.
      Verification: `tools/loop/tests/loop-selftest.sh --group driver` — 50 of 50 cases passed
      (`evidence/green-driver-group.log`, `evidence/green-driver-group.xml`).

## 3. The mutation set names the new invariant (`tools/loop/tests/loop-mutations.sh`)

- [x] 3.1 record `1123.1` pins `case_rels` back to the one hard-wired cases path and names
      `driver#aHunkInEachOfTwoCasesFilesSelectsBothCases` as the case that must fail. Verification:
      `bash tools/loop/tests/loop-mutations.sh --check` — 475 of 475 records apply to the file they name, and the
      record's red half is the run above.

## 4. Not this change

- [x] 4.1 the two start-up readers — the row/body/arm comparison and the `# files:` declaration map (issue #1122) — are
      untouched; they already read the profile's set. Verification: `git diff` over this change names
      `case_scan_files`, `case_files` and the declaration reader on no line.
- [x] 4.2 no body moves and no profile key is added: `LOOP_CASE_FILES` and `loop_case_core_files` read as the split's
      change (#1103, #1104) left them. Verification: the change's diff names `tools/loop/loop.conf` on no line.
