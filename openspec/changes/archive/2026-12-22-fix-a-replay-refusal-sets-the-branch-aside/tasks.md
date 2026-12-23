# Tasks — a replay refusal sets the kept branch aside

No compiled file is touched: the delta is one loop engine script, two case files, one mutation row, two layout
bounds, one guideline paragraph, one shipped-spec requirement and the change classification. The structural
checks of the files edited stand in for a build, and the focused runs stand in for the suite
(`guidelines/Build.md` §2).

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/land.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `land#aReplayRefusalSetsTheBranchAside`: a fixture branch with an archived change, green evidence and a
      commit that conflicts with the base; after `adopt_finished_exclusions` runs against the pre-screen's
      exclusion, `branch-state` answers `absent` for the old name, `loop/leftover/` holds the branch, and the
      exclusion's `adoptionRefusal` contains `replaying`. Register the name in the case list and dispatch
      table.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'land#aReplayRefusalSetsTheBranchAside'` fails on
      the base (`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`, 2026-12-21T23:56:36Z).
- [x] 1.2 `tools/loop/layout.tsv` — raise the `tests/cases/land.sh` row to 285 and the
      `tests/loop-case-index.sh` row to 850 with their reasons, so the new case and its arm fit.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` passes.

## 2. The fix

- [x] 2.1 `tools/loop/leftovers.sh` — in `adopt_finished_exclusions`, declare `leftover` local; when
      `$adoption_refusal` matches `*replaying*`, set the branch aside with `worktree.sh set-aside`; record the
      refusal when the branch read `adoptable` or the replay refusal set it aside, with the replay and the
      leftover name in the reason. Keep the `loop_state adoption-refused` line matching mutation `86.1`.
      Verify: `land#aReplayRefusalSetsTheBranchAside` passes and the neighbour land/run cases pass.
- [x] 2.2 `tools/loop/tests/loop-mutations.sh` — record mutation `1540.1` on `tools/loop/leftovers.sh` that
      drops the replay set-aside, guarded by `land#aReplayRefusalSetsTheBranchAside`.
      Verify: `bash tools/loop/tests/loop-mutations.sh 1540.1` reports the guard case RED, restores, and reports
      it green again (`evidence/mutation-1540-1.log`).

## 3. The prose, the delta and the classification

- [x] 3.1 `guidelines/Backlog.recipes.md` section "Refusals, records and the landing" — replace the "refused and recorded again on every run" clause
      with the set-aside rule, its guard case and the replay reason.
      Verify: `tools/look.sh 'replay' --path guidelines/Backlog.recipes.md` names the paragraph.
- [x] 3.2 `openspec/changes/fix-a-replay-refusal-sets-the-branch-aside/specs/agent-issue-loop/spec.md` — the
      modified requirement and the new scenario naming `land#aReplayRefusalSetsTheBranchAside`.
      Verify: `openspec validate fix-a-replay-refusal-sets-the-branch-aside` (the pre-existing long requirement
      warning is not an error without `--strict`).
- [x] 3.3 No new capability id is introduced by this change — the delta modifies the already-classified
      `agent-issue-loop` — so `tools/feature-list/specs.json` owes no line.
      Verify: `bash tools/gen-feature-list.sh --check-classification` reports `unclassified: 0`.

## 4. Evidence, structural checks and the archive

- [x] 4.1 Copy the red log and XML and the mutation log into `evidence/`, then run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-a-replay-refusal-sets-the-branch-aside --root .`
      and fix what it reports.
- [x] 4.2 Run the structural checks the gate's plan selects for this delta (`bash -n` on the edited shell
      files, `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
      `tools/check-todo-references.sh`, `tools/check-case-names.sh`, the bound case
      `driver#noEngineFileExceedsItsBound` if selected) and save their output under `evidence/`.
- [x] 4.3 Archive the change with `openspec archive --yes` so the delta merges into
      `openspec/specs/agent-issue-loop/spec.md` before the gate measures the tree.
