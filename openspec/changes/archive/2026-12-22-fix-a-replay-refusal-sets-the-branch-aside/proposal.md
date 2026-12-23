# Proposal — a replay refusal sets the kept branch aside

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `adopt_finished_exclusions` (`tools/loop/leftovers.sh:205-207` on base
`a4f676c0276b66cc2ffd2b05f81bb3b60cc06f76`) handles an adoption refusal by reading `branch-state` and
recording `adoption-refused` only while the branch reads `adoptable`; a branch whose commits do not replay
onto the base reads `diverged` at `tools/loop/worktree.sh:760-765` and is left under its `fix/issue-<N>-…`
name. The pre-screen offers that branch again at the next start (`tools/loop/prescreen.sh:249-264`), the
adoption replays the same commits, meets the same conflict (`tools/loop/worktree.sh:961-963`) and escalates
the item again, and this repeats on every start.

**Evidence, verified against the tree (issue #1540).** On base `a4f676c0276b66cc2ffd2b05f81bb3b60cc06f76`,
`tools/look.sh 'A branch whose replay conflicts'` prints `LOOK: 1 matches in 1 files` —
`guidelines/Backlog.recipes.md:1763` states the rule that a conflicting replay is refused and recorded again
on every run — and `tools/look.sh 'adoption-refused' --path tools/loop` prints `LOOK: 14 matches in 6 files`,
the refusal arm being `tools/loop/leftovers.sh:206`. `worktree.sh set-aside` already exists
(`tools/loop/worktree.sh:831-840`) and the pre-screen already uses it (`tools/loop/prescreen.sh:816`), so the
missing piece is only the refusal arm's handling of a `*replaying*` refusal.

**The red test.** `land#aReplayRefusalSetsTheBranchAside` (`tools/loop/tests/cases/land.sh`) on the base
commit, production files unchanged:

```
land#aReplayRefusalSetsTheBranchAside|   the branch that could not replay is no longer offered as a prior attempt: expected 'absent', got 'diverged'
--- land#aReplayRefusalSetsTheBranchAside[0] (exit 1)
FAIL land#aReplayRefusalSetsTheBranchAside
loop-selftest: 1 of 1 cases failed
```

`evidence/red-on-HEAD.log` is the whole run verbatim and `evidence/red-on-HEAD.xml` is its tally
(`tests="1" failures="1"`, `2026-12-21T23:56:36Z`, base `a4f676c0276b66cc2ffd2b05f81bb3b60cc06f76`).

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the rule in
"Version control belongs to the run's script, not to the agent" and its scenario "A finished attempt's branch
is merged and its item closed"; the delta modifies that requirement and adds one scenario there. The
`guidelines/Backlog.recipes.md` section "Refusals, records and the landing" (the routed section) carries the paragraph that
owns the rule, at the paragraph the route names.

**Surface counted before the plan.**

surface: 1 case added, 1 index row added, 1 production file edited (`tools/loop/leftovers.sh`), 2 bound rows
raised (`tools/loop/tests/cases/land.sh` and `tools/loop/tests/loop-case-index.sh` rows in
`tools/loop/layout.tsv`), 1 guideline paragraph edited, 1 spec requirement modified with 1 scenario added,
1 mutation row added — `tools/look.sh 'replay' --path tools/loop` prints `LOOK: 35 matches in 15 files`,
`tools/look.sh 'replay' --path guidelines/Backlog.recipes.md` prints `LOOK: 2 matches in 1 files`, and
`tools/look.sh 'adoption-refused' --path tools/loop` prints `LOOK: 14 matches in 6 files`.

## What changes

- `tools/loop/leftovers.sh` — in `adopt_finished_exclusions`, a refusal whose text names the replay
  (`*replaying*`) sets the branch aside through `worktree.sh set-aside` and records the refusal as before,
  with the replay and the leftover name in the recorded reason, so the branch is no longer at its
  `fix/issue-` name for the next pre-screen.
- `tools/loop/tests/cases/land.sh`, `tools/loop/tests/loop-case-index.sh` — add
  `land#aReplayRefusalSetsTheBranchAside`: a fixture branch whose commit conflicts with the base, then assert
  `branch-state` answers `absent` for the old name, `loop/leftover/` holds the branch, and the exclusion's
  recorded refusal names the replay.
- `tools/loop/tests/loop-mutations.sh` — record the mutation that drops the replay set-aside, guarded by the
  new case.
- `guidelines/Backlog.recipes.md` — replace the "recorded again on every run" sentence at the "Refusals, records and the landing" section with the
  set-aside rule and the guard case.
- `openspec/specs/agent-issue-loop/spec.md` (through this change's delta) — modify the requirement and add
  the scenario naming the new case.
- `tools/loop/layout.tsv` — raise the two test-file bounds for the added case and arm.

## Impact

Affected files: `tools/loop/leftovers.sh`, `tools/loop/tests/cases/land.sh`,
`tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`, `tools/loop/layout.tsv`,
`guidelines/Backlog.recipes.md`, `openspec/specs/agent-issue-loop/spec.md`,
`openspec/changes/fix-a-replay-refusal-sets-the-branch-aside/`.

No Android module, manifest, resource or native boundary is touched; the delta is the loop's own shell engine
and its cases and documentation. It is additive to behaviour (an extra set-aside before the existing record)
and changes no merge, no closure and no branch content. Rollback: revert the same files; the new branch name
left behind by a run is a kept `loop/leftover/` ref that `loop-clean.sh` sweeps when its patches land, and
reverting restores the previous `fix/issue-` handling without touching any commits.
