# Fix: the run and report groups live in their own cases files

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

`tools/loop/tests/loop-cases.sh` carried 25 344 lines and two groups were 47 % of it — `run#` 9 566 lines and
`report#` 2 299 — so a change to either group read and paid a file no bound holds, and every case-adding change read
past those two groups to reach the rest. The readers that let them live elsewhere landed first: the plural
`LOOP_CASE_FILES` (#1122), the per-path hunk map (#1123) and the index's own arm table (#1108). Measured at
`c79c3b06`:

- `tools/loop/loop.conf:448` — `LOOP_CASE_FILES=""`, which `tools/loop/tests/loop-selftest.sh:507` reads as the one
  file the suite has today: no value names a second cases file at all.
- `tools/loop/tests/loop-case-index.sh:588` — the declared set ends and the dispatcher's arm table begins at
  `:592`, so both groups' 252 rows and arms already live outside the file that holds their bodies.
- `tools/loop/tests/loop-cases.sh` — 199 `case_run_*` bodies and 53 `case_report_*` bodies, interleaved with the rest
  by topic, so their bodies are what keeps the file at 25 344 lines.

Root cause, one sentence: the two groups' bodies stand in the file the suite began in and the profile names no second
cases file, so a delta to either group pays a 25 344-line file and its whole suite.

The red case, `driver#theMovedGroupsLiveInTheirOwnFiles`, run on the base tree with this change reverted
(`evidence/red-on-base.log`, `evidence/red-on-base.xml`, 2026-11-29T19:58:41Z):

```
$ tools/loop/tests/loop-selftest.sh --case driver#theMovedGroupsLiveInTheirOwnFiles
driver#theMovedGroupsLiveInTheirOwnFiles|   the profile names the suite's three cases files, the file that stayed
first: expected 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh tools/loop/tests/cases/run.sh
tools/loop/tests/cases/report.sh"', got 'LOOP_CASE_FILES=""'
FAIL driver#theMovedGroupsLiveInTheirOwnFiles
loop-selftest: 1 of 1 cases failed
```

## What changes

1. **The two groups move, body for body.** `tools/loop/tests/cases/run.sh` (199 bodies) and
   `tools/loop/tests/cases/report.sh` (53 bodies) hold `run#` and `report#`; every body is byte-identical to the lines
   the one file carried, and a body's `# files:` line travels with it. `tools/loop/tests/loop-cases.sh` keeps the other
   23 groups, the helpers and its own `loop_shell_cases`.
2. **The profile names the three files.** `LOOP_CASE_FILES` names them in the order the suite sources them
   (`loop-cases.sh`, `cases/run.sh`, `cases/report.sh`), which is the only place the set is spelled.
3. **Each file declares its own rows, from the one declaration.** `loop-case-index.sh` gains
   `loop_shell_cases_moved <group>` and `loop_shell_cases_kept <group>` over `LOOP_SHELL_CASES`, so a moved file
   answers for its group and the file that stayed answers for the rest, and neither spells a row a second time
   (#1108).
4. **A nested suite reads the profile's set.** `nested_tree` writes the two cases files the nested suite does not use
   and declares nothing in them: a path the profile names is sourced, never skipped, so a fixture tree is the union of
   what its files hold rather than of the paths that happen to exist.
5. **One guard case.** `driver#theMovedGroupsLiveInTheirOwnFiles` holds the move's claims: the profile's three files in
   that order, each moved file answering for its own group and no row of another, every row of the index's group
   declared by that group's file, no case reading back `<undeclared>`, and the suite still opening with
   `state#initAndShowRoundTrips`.

## Surface

`surface: 2 cases files added, 1 case added (1 row + 1 arm), 0 case bodies changed, 2 helper functions added —
tools/look.sh 'case_run_|case_report_' and grep -c over the base file`

Measured on the base: 199 `run#` bodies and 53 `report#` bodies move; the new case is the only body the change writes,
and its row and arm are added to `loop-case-index.sh` before `driver#theCaseIndexIsItsOwnFile` so that case's own
"the set ends with the row this change added" assertion keeps holding.

## Bound

No case body changes and no group beyond the two moves: the other 23 groups, their rows, arms and `# files:` lines are
untouched (the sibling item moves them). `run#` is not chunked further (#1106 owns that once the file exists), the
hunk map (#1123) and the two start-up readers (#1122) are unchanged, and `--case`, `--group`, `--files`, `--list` and
`--case-files` select and print what they printed for every id — `--list`'s order follows the profile's file order for
the moved ids, and its first row is unchanged.
