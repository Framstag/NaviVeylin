# Design — the case groups are each their own file

## D1: a group's file holds bodies and answers no row

The declared set `LOOP_SHELL_CASES` and the dispatch table are the suite's index, and issue #1108 put them in
`tools/loop/tests/loop-case-index.sh` for exactly this reason: they are the two regions a case-adding change must read
to add or select a case, and they are 1 185 lines against the 25 344 the bodies took. So a group's file holds that
group's bodies only, and its own `loop_shell_cases()` prints nothing (`tools/loop/tests/cases/census.sh:7`).

Two alternatives were rejected. *Rows beside the bodies* — each group file declaring its own rows, the shape
`LOOP_CASE_FILES`'s comment described when the plural readers landed (#1122) — would put the set back into 21 files and
make the suite's order depend on the order the profile names them in, which is one edit away from a case that exists
and never runs. *A generated index* would make the index a build output and the suite's own readers read it before any
step that could generate it.

The cost the choice pays: a reader adding a case now reads the index (1 185 lines) and its group's file, and the
`driver#everyCaseDeclaresTheFilesItCanReach` guard still reads the glue file's bodies, which is why the run#/report#
remainder is the sibling item's and not this one's.

## D2: a group is whole in its file or it is not moved

`driver#everyGroupIsItsOwnCasesFile` (`tools/loop/tests/cases/driver.sh:1692`) asserts four things per group: the file
exists, the profile names it, the file answers one body per row the index hands the group, and no body of the group is
left at the glue file's top level. The third is the one that catches a half-move — a body left behind still runs, so
the suite is green while the read a case-adding change owes is not what the change claims. That is the red the item is
measured by, and the mutation that produces it is one group's bodies appended back to the glue file with its own file
reduced to its header (`evidence/red-on-base.log`).

The count is per group and taken from the index, not from a list spelled in the case: a case that spells the group's
row count is a second declaration of the set, and the two would drift.

## D3: the profile names the files, and the gate owes them

`LOOP_CASE_FILES` names the glue file and the 21 group files (`tools/loop/loop.conf:451`) because the suite sources
what the profile names, in that order, and answers nothing for a file nothing names. The profile's own rule — every
path a step's tools read is a glob that owes that step's command set — then requires
`tools/loop/loop.conf:1087` to carry `tools/loop/tests/cases/*` for the suite's `--from-git` step and for
`loop-mutations.sh --check`: without it a delta that edits one case body would owe the declaration guard and nothing
else, and the suite that body belongs to would not run.

The gate's step list dedupes on the command, so the rows cost this change nothing beyond what `tools/loop/*` and the
glue file already owed it.

## D4: what the glue file still holds, and why

`tools/loop/tests/loop-cases.sh` is 13 251 lines after the move: the glue, the helper map and core token set, and the
252 `run#`/`report#` bodies. Two things in it look like leftovers and are not:

- the ten `case_stub_*` bodies are the nested stand-in suite a `run#` case writes into a throwaway tree — they sit
  inside a single-quoted string, the index hands `stub#` no row, and moving them would move a `run#` fixture into a
  file whose group has no rows.
- `run#`/`report#` are the sibling item's 252 bodies, and this change's bound says it does not touch them.

## D5: the records follow the bodies

The mutation set quotes a line of the file a case lives in, so three records moved with their case:
`54.11`, `80.2` and `53.10` (`tools/loop/tests/loop-mutations.sh:387`,
`tools/loop/tests/loop-mutations.sh:520`, `tools/loop/tests/loop-mutations.sh:533`). `53.10` mutates a *different* case's
`# files:` line and runs the declaration guard over it, which is why its file is `cases/gate.sh` and its case is
`driver#everyCaseDeclaresTheFilesItCanReach`; `loop-mutations.sh --check` is what proves the three still apply
(`evidence/mutations-check.log`, 477 of 477).
