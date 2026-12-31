# Proposal — the loop delivers submodule work

## Why

The loop cannot deliver an item whose fix lands in `libosmscout`: the pre-screen refuses any item carrying a line
beginning `The fix lands in the submodule` (`tools/loop/prescreen.sh:298-305`, verdict `needs-decision`), and
`worktree.sh end-item` commits only the superproject — the run never commits or pushes inside the submodule, so the
gitlink would name a commit no clone could fetch. Open items #30 and #1824 sit parked on that rule with
`agent/needs-decision` + `status/on-hold`, and the owner has now authorised the loop to work there: commit and push
on the submodule's `naviveylin-local` branch, open focused pull requests to upstream `master`, and never merge them.

## What Changes

- **REMOVE the pre-screen refusal** for items stated to land in the submodule: the marker line and a path naming
  the module no longer change the verdict; such items queue like any other.
- **ADD submodule commit and push to delivery**: the run commits the item's submodule changes on the configured
  module branch (`naviveylin-local`) inside the worktree's module clone, bumps the parent gitlink in the same
  delivery, and pushes the branch fast-forward (rebasing the module commit onto a moved `origin/naviveylin-local`,
  never force-pushing) before publishing the parent branch.
- **ADD a focused upstream request per submodule item**: a fresh branch cut from the configured upstream base
  (`master`), the item's module commit(s) cherry-picked onto it, pushed, and a pull request opened through the
  forge; its number is recorded in the item's record. The run SHALL NOT ask the forge to merge it.
- **ADD the refusal path**: a cherry-pick conflict, refused push or forge refusal makes the item record name the
  refusal and its cause while the parent change still lands on the pushed module commit.
- **ADD review and gate coverage**: a submodule delta owes the profile's compiled step, and the review round's diff
  carries the module's own changes (today it shows only `Subproject commit <sha>`).
- **Document the new permission** in `guidelines/Backlog.md` §7 and remove the marker paragraph from
  `.pi/skills/create-issue/SKILL.md`.

- Additive for the loop: one behaviour removal (the pre-screen refusal) and no persisted data or schema. Rollback:
  revert the change's commit set (loop scripts, `loop.conf` keys, spec delta, docs); items previously refused
  return to `needs-decision` through the restored pre-screen rule.
- Native scope: the change is tooling; the submodule patches it enables are **submodule patches** on
  `naviveylin-local` plus a focused upstream pull request, never a local override in the bridge module.

## Capabilities

- **New Capabilities**
  - none (the loop capability already exists).
- **Modified Capabilities**
  - `agent-issue-loop` — remove "The pre-screen refuses only a fix stated to land in the submodule"; add the
    delivery, focused upstream request, refusal-path and review/gate requirements.

## Impact

- `tools/loop/prescreen.sh` — drop `states_the_fix_lands_in_the_submodule` and its refusal clause; fixtures and
  cases in `tools/loop/tests/fixtures/scenarios/submodule/`, `tools/loop/tests/loop-cases.sh`,
  `tools/loop/tests/loop-mutations.sh`.
- `tools/loop/worktree.sh` — module branch checkout in `sync_submodule`; submodule commit in `end-item` and
  `commit-interrupted`; rebase-onto-remote and push before parent publish; adopt/resume paths.
- `tools/loop/leftovers.sh` / `tools/loop/run.sh` / `tools/loop/close-arm.sh` — module push, focused upstream
  request creation, item-record field, no-merge guard; `park_dirty_submodules`, `submodule_only_dirt`,
  `place_submodule_pin` must keep item module work.
- `tools/loop/evidence.sh` — `write_review_diff` appends the module's diff; `loop_change_identity` covers it.
- `tools/loop/loop.conf` — `LOOP_SUBMODULE_BRANCH`, `LOOP_SUBMODULE_UPSTREAM_BASE`, compiled-pattern entry for the
  module path; `tools/loop/layout.tsv`, `tools/loop/shared.tsv`, `tools/loop/events.tsv` for files/functions added.
- `guides` docs: `guidelines/Backlog.md` §7 (loop pre-screen paragraph), `guidelines/DesignNative.md` §5 (the
  module patch/push ownership rule), `.pi/skills/create-issue/SKILL.md` (drop the marker paragraph).
- Tests: `tools/loop/tests/loop-cases.sh`, `tools/loop/tests/cases/*`, `tools/loop/tests/loop-mutations.sh`,
  `tools/loop-selftest.sh --list` case count, `tools/check-portability.sh` (no project value in an engine file).

surface: 7 loop files, 5 requirements added and 1 removed in `agent-issue-loop`, 8 scenarios — counted with
`grep -hc '^#### Scenario:' openspec/changes/the-loop-delivers-submodule-work/specs/agent-issue-loop/spec.md`.
