# Tasks — a round that answered nothing leaves a clean tree

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## 1. The arm tidies up after itself

- [x] 1.1 `tools/loop/run.sh`, at the top of the arm that ends on a change child whose answer carries no line the run
      reads (before the recorded retry and before the stop): read the kept worktree's own `git status --porcelain`,
      and where it is not empty call `own_leftovers_of "$issue" || { keep_leftovers "$issue"; [ -z "$leftover_patch" ]
      || own_leftovers="$own_leftovers$issue "; }` and then `discard_kept_worktree answer-empty-discard
      "$answer_empty_leftovers"`. Verify: `bash -n tools/loop/run.sh` exits 0 and
      `tools/look.sh 'answer-empty-discard' --path tools/loop/run.sh` names the one call and its comment.
- [x] 1.2 A discard that cannot make the tree clean ends the arm there: the repair's own `reset-cannot-discard` is
      emitted by `tools/loop/leftovers.sh:513`, and the arm answers it with a `stop_run` naming what it could not
      discard plus `break`, so no retried child is started over the paths it printed.
- [x] 1.3 The record is written once: the arm uses `own_leftovers_of` (`tools/loop/leftovers.sh:400`), the guard
      `tools/loop/worktree-arm.sh:201` already uses, so a patch this run wrote is not replaced by a header and a
      residual.
- [x] 1.4 The owning rule, `guidelines/Backlog.recipes.md` §7d, carries the sentence beside the child-silence
      paragraph it belongs to (the paragraph that ends at `… 970.1 the record that keeps the first.`): what the arm
      does with the work the silent round left, the case and the mutation that keep it. Verify:
      `tools/look.sh --section 'What it does with a phase that answers nothing' --path guidelines/Backlog.recipes.md`
      prints the addition, and `bash tools/check-doc-routes.sh` and `bash tools/tests/check-doc-routes-selftest.sh`
      still pass (the gate's own steps).

## 2. The case, red first

- [x] 2.1 `run#aRoundThatAnsweredNothingTwiceLeavesACleanTree` in `tools/loop/tests/cases/run-8.sh`: a project whose
      stub worker writes a refusing `pre-commit` hook and answers nothing, twice, with `LOOP_RETRY_MAX=1` and no
      delay; the assertions are the run ends on its own stop, the silence spends the recorded retry and starts no
      third child, the retry names the phase and the attempt, the item's patch exists and carries the round's work, the
      record is written once, the kept worktree's own status is empty, no start is refused for the round's own dirt,
      the item is left for the next round rather than blocked over the dirt, and the case leaves no dirt of its own in
      the project.
- [x] 2.2 The case is named in `tools/loop/tests/cases/run-8.sh`'s `loop_shell_cases` and reached by an arm in
      `tools/loop/tests/loop-case-index.sh`; its body declares the files it can reach on its first line. Verify:
      `bash tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach` and
      `--case driver#theCaseIndexIsItsOwnFile` — each `PASS`.
- [x] 2.3 Red on the base: with the hunk in `tools/loop/run.sh` reverted, the case fails at
      `the round's work was discarded without a record` (2026-12-07T00:24:44Z, `evidence/red-on-head.log`).
- [x] 2.4 Green with the hunk: `bash tools/loop/tests/loop-selftest.sh --case
      run#aRoundThatAnsweredNothingTwiceLeavesACleanTree` prints `PASS` (`evidence/green-case.log`).

## 3. The falsification

- [x] 3.1 `tools/loop/tests/loop-mutations.sh` record `1237.1`: the arm's discard turned into `if false && !…`, so the
      record is written and the tree is not cleared. Verify:
      `bash tools/loop/tests/loop-mutations.sh --only 1237.1` prints `RED 1237.1 …` with the case's line
      `the retried start meets no work of this round's own: expected '', got 'A  demo-fix.txt'`,
      `restore 1237.1 … green again`, and `not-noticed: 0` (`evidence/mutation-1237.1-red.log`).
- [x] 3.2 `bash tools/loop/tests/loop-mutations.sh --check` reads the record without applying it (the gate's own step).

## 4. The gate

- [ ] 4.1 The change is **archived** with the delta it merges — the step this attempt did not take: the live directory is gitignored (`.gitignore:82`), so `end-item` could not carry it and the run blocked on "no archived change appears in the run's diff". The archive is what the run's own merge then lands.
- [x] 4.2 The gate was run once by `./tools/loop/gate.sh` from the change root; its `LOOP-GATE` line is copied into the report and its tallies into this change's `evidence/`.
