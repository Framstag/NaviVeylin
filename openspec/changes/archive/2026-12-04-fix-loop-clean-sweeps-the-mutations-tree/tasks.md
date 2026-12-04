# Tasks — the sweep names the mutation harness's scratch tree

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## 1. The red case

- [x] 1.1 `tools/loop/tests/cases/clean.sh` — `clean#reportsWithoutApplyAndRemovesWithIt` builds
      `loop-mutations.stale` beside `loop-selftest.stale`/`fresh`, writes one mutated copy into it
      (`$LOOP_ENGINE/leftovers.sh`) and saves the engine's own copy as `$d/engine-before.sh`.
- [x] 1.2 Its assertions: the report names `loop-mutations.stale` and calls it the harness's own, whose files are
      mutated copies; `--apply` leaves no such tree and `cmp` proves the engine file was never read back; the tally
      is 3 paths, not 2, and the bytes it removed are the bytes it reported.
- [x] 1.3 Verify red on the base: `LOOP_ENGINE=<the base commit's tools/loop> bash
      tools/loop/tests/loop-selftest.sh --case 'clean#reportsWithoutApplyAndRemovesWithIt'` — `FAIL`, the report
      names no `loop-mutations.stale` — `evidence/red-on-head.log`.

## 2. The sweep

- [x] 2.1 `tools/loop/loop-clean.sh` — the glob list iterates both names (`$LOOP_SELFTEST_PREFIX` and
      `loop-mutations.`), under the invocation's scratch root and the kept worktree's.
- [x] 2.2 The same file — `tree_kind` names a harness tree as the harness's own, whose files are mutated copies, and
      is appended to the `would remove` and `removed` lines; the age gate, the symlink refusal, the process sweep
      and the counters stay shared with the suite's trees.
- [x] 2.3 Verify: `bash -n tools/loop/loop-clean.sh` exits 0, and `tools/look.sh 'mutations_prefix' --path
      tools/loop/loop-clean.sh` names its definition, the four globs, the `case` and the two `say` lines.
- [x] 2.4 Verify green: the same case in this tree — `PASS` — `evidence/cases-1.log`.
- [x] 2.5 Verify the arms beside it are untouched: `clean#reportsTheWorktreesScratchTreesToo`,
      `clean#worktreeDotSweepsTheOneRootOnce` and `clean#sweepsOnlyWhatIsInTheBase` — `PASS` — `evidence/cases-2.log`.

## 3. The guideline

- [x] 3.1 `guidelines/Backlog.recipes.md`, "Leftovers, the report and the queue" — the paragraph that names the two roots now names the two names the
      loop's trees carry, records the measurement of the 34 MB tree, and says the harness's tree is removed whole
      and never read back.

## 4. The change's own evidence, then the gate

- [x] 4.1 Copy the logs into `evidence/`, confirm `tools/feature-list/specs.json` names the capability
      (`agent-issue-loop`) and that this delta adds no unnamed id, and run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-loop-clean-sweeps-the-mutations-tree --root .`.
- [x] 4.2 Archive the change with its delta, then run the gate once: `./tools/loop/gate.sh` — the `LOOP-GATE` line is
      the gate's own, copied.
