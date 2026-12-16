# The kept patch's two arms are falsified by a record each

## Why

`#1127` added two assertions for the outside-write restore's patch arm to
`run#childWriteOutsideTheWorktreeIsNoted`: that the patch the run keeps carries the path the round wrote
(`tools/loop/tests/cases/run-3.sh:836`) and that it applies to the tree the run started on (`:842`). No record in
`tools/loop/tests/loop-mutations.sh` names either arm, and `#1127`'s own recorded proof reddens `:801`, an assertion
the case already carried.

- **root cause** — the mutation set stops short of the kept patch's own content and of the tree it is applied
  against: the four records that name this case (`12.3`, `1126.1`, `1099.1`, `1142.1`, per `tools/look.sh
  'childWriteOutsideTheWorktreeIsNoted' --path tools/loop/tests/loop-mutations.sh`) mutate the difference line, the
  restore, the record directory and the restore's own result, and none of them touches the untracked-path walk that
  writes the `+++ b/<path>` hunk or the copy of `HEAD` the applicability is read against.
- **red case** — on the base commit `49b9e8fa34cad1c7d21a275292d0a6847b738977` the records do not exist:
  `git show 49b9e8fa34cad1c7d21a275292d0a6847b738977:tools/loop/tests/loop-mutations.sh | grep -c '1141\.'` prints
  `0`, and no record of the set mutates `run-3.sh:836` or `:841`. With this delta `--only 1141.1` reddens the case at
  `:836` — `and the patch carries the path the round wrote: '+++ b/demo-owned.txt' not found in: diff --git
  a/caller/demo-theirs.txt b/caller/demo-theirs.txt` (`evidence/mutation-1141.1.log`, 2026-12-16T14:49:58Z, red 13.4 s)
  — and `1141.2` reddens it at `:842` — `caller/demo-theirs.txt: No such file or directory` then `the kept patch
  applies to the tree the run started on` (`evidence/manual-red-1141.2.log`), which is the case the record is
  selected for in `evidence/mutation-1141.2.log`.
- **requirement** — `agent-issue-loop`, "an arm a case adds for the kept patch is falsified by a record".
- **route** — `guidelines/BuildEvidence.md` §4e "Falsification, flakes and scheduling traps": a guard has to fail
  against the revision it claims to guard, and the case has to assert the positive fact.

LOOP-ROUTE: guidelines/BuildEvidence.md §4e

## What changes

Two records in `tools/loop/tests/loop-mutations.sh`, and nothing else:

| record | file mutated | arm it reddens |
|---|---|---|
| `1141.1` | `tools/loop/leftovers.sh:298` — the untracked-path walk that writes the `+++ b/<path>` hunk | `run-3.sh:836` |
| `1141.2` | `tools/loop/tests/cases/run-3.sh:841` — the copy of `HEAD` the patch is checked against | `run-3.sh:842` |

Both arms are load-bearing; what was missing is the record that reddens them, so no production line changes and no
case is rewritten.

- **surface** — 2 records added, 0 cases added, 0 cases rewritten, 0 fixtures realigned —
  `tools/look.sh 'childWriteOutsideTheWorktreeIsNoted' --files --path tools/loop` (4 files, 9 matches; the mutation
  set holds 4 of them) and `tools/look.sh 'childWriteOutsideTheWorktreeIsNoted' --path
  tools/loop/tests/loop-mutations.sh` (4 records before this change, 6 after).
