# A landing claim is read against the remote's base branch, so a commit the remote never received closes nothing

## Why

- **Root cause** ⊨: `tools/issues/close.sh:334-342` resolves `base_branch` from the profile's `baseBranch`
  (`main`, `tools/tooling.json:5`) and then reads `${base_branch}^{commit}` — a *local* branch — before asking
  `git merge-base --is-ancestor`. A commit that only ever existed in this working copy is therefore a landing as far
  as the closure is concerned.
- **Observed** ✗: 2026-12-29, this clone — the previous cycle closed #1620 reporting its attempt as a finished
  attempt the base did not have, and the commit it named (`aad747128`, 19 files, +460 lines) was on `main` alone:
  `git log --oneline origin/main..main` answered it, `origin/main` did not. `adopt-item` cherry-picks a finished
  attempt into the project tree (`tools/loop/worktree.sh:1040-1047`) and pushes nothing (#1788), so this is a state
  the loop produces by itself, and the next start refuses it (`tools/loop/run.sh:739-750`).
- **The same rule in the loop** ⊨: `tools/loop/lib.sh:696` (`loop_landed_on_base`) reads `loop_base_ref`, the same
  local branch, and `tools/loop/labels.sh:277-295` asks it *before* it writes `status/fixed-by`. Read against
  `origin/<base>` in `close.sh` alone, the loop's own pre-check would pass where the closure then refuses, and the
  item would be left settled on a fix the remote does not have — the half-written item #715 removed.
- **Red test** ⊨: `close#aLandingClaimTheRemoteDoesNotCarryIsRefused` fails on the base
  (`evidence/red-on-HEAD.xml`, 2026-12-29T15:05:30Z, tests=2 failures=2) with `expected '3', got '0'`: a
  closure naming a commit only the local base carried closed the item, and the loop's own pre-check let it through.
  The second case the recording names, `labels#closeRefusesACommitTheBaseDoesNotCarry`, is
  `labels#aCommitOnlyTheLocalBaseCarriesIsRefused` on this base.
- **Owning requirement** ⊨: `openspec/specs/issue-backlog/spec.md:338-351` ("A closure's evidence is a claim about
  the base branch") and `openspec/specs/agent-issue-loop/spec.md:4874-4887` ("The loop's closure is refused when the
  base does not carry the commit").
- **Route**: `guidelines/Backlog.md §4` — I4, "closure is the only terminal state and carries evidence".
  LOOP-ROUTE: guidelines/Backlog.md §4. No
  guideline section states which ref that evidence is read against; `tools/doc-routes.json` derives
  `BacklogTooling.md §9` for `tools/**`, and §9 states the check registry rather than the closure's claim, so this
  change owes no guideline edit and says so here.

## What changes

- `tools/issues/close.sh` resolves the base as `origin/<baseBranch>` where this tree carries that ref, and falls
  back to the local branch where it carries none; the refusal names the ref it read and, for a remote-tracking ref,
  asks for a push instead of an adopt.
- `tools/loop/lib.sh` gains `loop_landed_base_ref`, the one resolution of that ref, and `loop_landed_on_base` reads
  it; `tools/loop/labels.sh` names it in its refusal, so a refused closure writes nothing at all.
- Two capability deltas: `issue-backlog` (the tooling's closure) and `agent-issue-loop` (the loop's own closure),
  because one rule has two owners — the shape #715 landed in.
- Surface, counted: 5 sites in 5 files carry the rule and its cases — `tools/issues/close.sh`,
  `tools/loop/lib.sh`, `tools/loop/labels.sh`, `tools/issues/tests/issue-tooling-cases.sh` (one case added, one
  extended) and `tools/loop/tests/cases/labels.sh` (one case added) — plus the two deltas, the engine's
  `layout.tsv`/`shared.tsv` rows and one `tools/feature-list/specs.json` line.
  `tools/look.sh 'not-on-base'` → `LOOK: 19 matches in 12 files`, of which 10 are live code, specs and cases and 9
  are archived change records that no edit here touches.
- Repair of a base red this gate would otherwise count: `guidelines/Backlog.recipes.md` states
  `LOOP_CHILD_TURNS_MAX_WORKER_TAIL` as 65 while `tools/loop/loop.conf:298` records 120 — base commit `599ef7ac6`
  raised the bound and left the prose behind, so `tools/check-doc-values.sh` refuses the tree with
  `LOOP-CHILD-TURNS-MAX: worker-tail prose 65 config 120` and `tools/tests/check-doc-values-selftest.sh` fails its
  `values#proseMatchesTheProfile` case. The row is brought to 120 with the profile's own reason. It introduces no
  capability: `openspec/specs/documentation-ownership/spec.md` already requires a documented bound to state the
  value the profile records.
- Consequence named: a run that lands only on its local base (`--push no`, the default) can no longer close its
  items until the base is pushed. That is the item's own reading — a repository whose base its remote does not hold
  cannot serve as evidence — and it is what `tools/loop/run.sh:739` already refuses to start in.
