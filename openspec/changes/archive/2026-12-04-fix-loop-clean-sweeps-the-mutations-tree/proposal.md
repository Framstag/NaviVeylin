# Fix: the sweep names the mutation harness's scratch tree

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Why

**Observed.** The sweep iterates `"$LOOP_TMP_DIR/$LOOP_SELFTEST_PREFIX"*` and the kept worktree's root
(`tools/loop/loop-clean.sh:137-142` before this change), so a `loop-mutations.*` tree is never listed, never aged
and never removed. `leftover_pids` (`tools/loop/loop-clean.sh:121`) only visits the directories that loop iterates,
so a case suite a killed mutation pass left polling inside such a tree is not ended either.

**Measured** (2026-12-02, the item's own record): `.pi/tmp/loop-mutations.Wus9RQ`, 34 MB, mtime `2026-11-23 21:47`,
holding `12.1.worktree.sh`, `90.1.run.sh`, `91.1.run.sh` — backups of mutated engine files, 213 171 B each — and
`case.out`. A report run that evening listed thirteen `loop-selftest.*` trees and not this one. The harness makes
that name itself (`tools/loop/tests/loop-mutations.sh:1825`, `mktemp -d "$scratch_root/loop-mutations.XXXXXX"`).

**The mechanism, in one sentence.** The one name the harness creates its tree under is written in the harness and
read by nothing else, while the sweep iterates the one name `lib.sh` records
(`tools/loop/lib.sh:65`, `LOOP_SELFTEST_PREFIX`), so the tree its `SIGKILL` leaves behind is named by no report and
the harness's own `EXIT` trap is its only remover.

**The red test.** `clean#reportsWithoutApplyAndRemovesWithIt` — the case already builds a stale and a fresh
`loop-selftest.*` tree under a scratch root it writes; it now builds `loop-mutations.stale` beside them, and on the
base engine's `tools/loop` it fails at its first new assertion,
`'loop-mutations.stale' not found in: … would remove 2 path(s), 94208 B` — `evidence/red-on-head.log`, case
`clean#reportsWithoutApplyAndRemovesWithIt`, `FAIL`, 1 of 1 cases failed.

**Surface.** `tools/look.sh 'LOOP_SELFTEST_PREFIX|mutations_prefix' --files` — 16 matches in 9 files, of which the
list the sweep walks is written in `tools/loop/loop-clean.sh` (7) and asserted in `tools/loop/tests/cases/clean.sh`
(2); the rest are the prefix's own definition (`lib.sh`), the suite's sweep of its scratch root
(`loop-selftest.sh`), an engine file list (`shared.tsv`) and archived proposals. Surface: 1 case rewritten
(`clean#reportsWithoutApplyAndRemovesWithIt`), 1 production file (`tools/loop/loop-clean.sh`), 1 guideline section
(`Backlog.recipes.md`, "Leftovers, the report and the queue") realigned.

## What Changes

- `tools/loop/loop-clean.sh` — the scratch-tree arm's glob list iterates both names the loop's trees carry
  (`$LOOP_SELFTEST_PREFIX` and `loop-mutations.`), under the invocation's scratch root and the kept worktree's, and
  a harness tree is named as the harness's own, whose files are mutated copies, on the `would remove`/`removed` line.
- `tools/loop/tests/cases/clean.sh` — `clean#reportsWithoutApplyAndRemovesWithIt` builds a stale
  `loop-mutations.stale` tree beside the suite's, asserts the report, the removal, the untouched engine file and the
  byte tally (3 paths, not 2).
- `guidelines/Backlog.recipes.md` — "Leftovers, the report and the queue" names the two names and says the
  harness's tree is removed whole and never read back.

## What it delivers

The sweep iterates **two** names instead of one: `$LOOP_SELFTEST_PREFIX` and `loop-mutations.`, each under the
invocation's scratch root and under the kept worktree's, with the age rule, the symlink refusal and the process
evidence the existing arm already applies. A tree whose name is the harness's is named as the harness's own — its
files are the mutations a killed pass planted, not the engine — and it is removed whole; no file of it is read back.

Header, totals, `--apply` semantics and every other arm of the report are unchanged.
