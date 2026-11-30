# Tasks — #1129, the run and report groups live in their own cases files

## 1. The rows are read by group (`tools/loop/tests/loop-case-index.sh`)

- [x] 1.1 `loop_shell_cases_moved <group> …` and `loop_shell_cases_kept <group> …` read `LOOP_SHELL_CASES` and print
      the rows of those groups / of the others, in declaration order, so one declaration serves three files.
      Verification: `driver#theMovedGroupsLiveInTheirOwnFiles` reads each moved file's own `loop_shell_cases` in a shell
      of its own and asserts every line is a row of that group and that the count equals the index's own count for it.
- [x] 1.2 The index's header says it is sourced from the top of each cases file the profile names, not once from the
      one file. Verification: `driver#theCaseIndexIsItsOwnFile` still holds the two regions are its own only (green).
- [x] 1.3 `tools/loop/layout.tsv`'s row for the index names `loop_shell_cases_moved` and `loop_shell_cases_kept` in its
      `owns` cell, because the table is read against the file in both directions and two functions a cell does not
      carry refuse the case. Its bound does not move: 1 222 lines against 1 482. Verification:
      `driver#anOwnedFunctionIsInItsOwnersFile` is green, and so is the whole `driver` group (52 cases) beside it.

## 2. The bodies move (`tools/loop/tests/cases/run.sh`, `cases/report.sh`)

- [x] 2.1 199 `case_run_*` bodies are in `cases/run.sh` and 53 `case_report_*` bodies in `cases/report.sh`, each body
      byte-identical to the base file's lines including its `# files:` line; each file sources the index and answers
      `loop_shell_cases` from its own group. Verification: `git diff` over the base shows every moved body as context
      in the new file, and `--case-files` reads back the same declarations for both ids with no `<undeclared>`.
- [x] 2.2 `loop-cases.sh` answers `loop_shell_cases_kept run report` followed by the core's own list, and its
      quota-stub comment, which the base file carried above that helper, is restored beside it. Verification:
      `driver#everyCaseDeclaresTheFilesItCanReach` and `state#initAndShowRoundTrips` are green, and `--list` still
      opens with `state#initAndShowRoundTrips`.

## 3. The profile names the three files (`tools/loop/loop.conf`)

- [x] 3.1 `LOOP_CASE_FILES` names `tools/loop/tests/loop-cases.sh tools/loop/tests/cases/run.sh
      tools/loop/tests/cases/report.sh`, in source order, with the comment above it saying so. Verification: the new
      case asserts the line byte for byte, and `--list` lists a row of each of the three files.

## 4. A nested suite reads the profile's set (`tools/loop/tests/loop-cases.sh`)

- [x] 4.1 `nested_tree` writes `tests/cases/run.sh` and `tests/cases/report.sh` in the fixture tree, each declaring no
      row, so a nested suite sources every path the profile names. Verification: every nested-fixture case that copies
      the profile (`clean#interruptedSuiteRemovesItsScratchTree`, `driver#aSecondCasesFileIsVisibleToBothStartUpReaders`
      and their siblings) is green in the gate's own selection.

## 5. The guard the item names

- [x] 5.1 `driver#theMovedGroupsLiveInTheirOwnFiles` is written in `loop-cases.sh`, listed in `LOOP_SHELL_CASES` and
      dispatched by `loop_run_shell_case` before `driver#theCaseIndexIsItsOwnFile` (so that case's "ends with the row
      this change added" assertion keeps holding), with a first-line `# files:` declaration the registration guard
      accepts. Verification: the case is red on the base tree (`evidence/red-on-base.xml`) and green on the change
      (`evidence/green-on-change.xml`).

## 6. The owning guideline carries the split (`guidelines/Backlog.recipes.md`, the gate-and-its-suite section)

- [x] 6.1 The section's sentence that said the index is "sourced once from the top of the cases file" and that the suite's
      cases file is `loop-cases.sh` "today" names the three files the profile names and the split that put two of them
      beside it. Verification: `tools/look.sh 'LOOP_CASE_FILES' --path guidelines/Backlog.recipes.md` reads the change
      back, and `tools/loop/evidence-check.sh` resolves the route line against the section heading (C6).
