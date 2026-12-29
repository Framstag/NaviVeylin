# Proposal — a replay never advances the base past its remote

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Observed ✗.** `cmd_adopt_item` (`tools/loop/worktree.sh:1046`, the replay arm it used to have at
`gitr cherry-pick $commits`) cherry-picked a divergent adoption branch onto the base branch in the project tree and
then reported `adopted:` without publishing it. The next run's pre-flight (`tools/loop/run.sh:739`) refused the base
at exit 5 because `origin/main..main` was non-empty, and nothing in the loop could repair the state. A branch carrying
a cut child's `wip:` commit (`tools/loop/worktree.sh:612`, `Loop-Interrupted:` trailer) was adopted as if it were an
answer and was fast-forwarded onto the base.

**Root cause, one sentence.** The adoption path replays a branch the base cannot fast-forward onto the base branch
itself, leaving the base ahead of `origin/<base>` — the very state the run's pre-flight refuses — and accepts a
`Loop-Interrupted:` commit as an answer, while the report has no land action for the base-ahead stop reason.

**The red test, on base `3286dcf90225ad6470d525ed6cfcdf1da035a04f`.** The three new/rewritten cases in
`tools/loop/tests/cases/land.sh` and the report assertion in `tools/loop/tests/cases/run-9.sh` fail on the base
(`evidence/red-on-base.log`, `evidence/red-on-base.xml`, 2026-12-29T07:02:53Z; tests=4 failures=4):

```
FAIL land#aReplayRefusalLeavesNoConflictMarkerBehind   expected '5', got '2'
FAIL land#aReplayThatWouldAdvanceTheBaseIsRefused      expected '0', got '1'
FAIL land#aWipCommitIsNeverAdopted                     expected '5', got '0'
FAIL run#theBaseAheadOfItsRemoteIsRefused              report prints land 0
```

**Green focused run.** `evidence/green-on-change.log`, `evidence/green-on-change.xml` (2026-12-29T07:03:42Z;
tests=5 failures=0): `land#aReplayRefusalLeavesNoConflictMarkerBehind`, `land#aReplayThatWouldAdvanceTheBaseIsRefused`,
`land#aWipCommitIsNeverAdopted`, `land#aReplayRefusalSetsTheBranchAside`,
`run#theBaseAheadOfItsRemoteIsRefused`.

**Owning requirement.** `agent-issue-loop` — "Version control belongs to the run's script, not to the agent" and the
new requirement "An adoption never advances the base past its remote or takes a cut child's commit" in
`specs/agent-issue-loop/spec.md` of this change.

**Owning guideline section.** `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" — states the
base-ahead pre-flight, the refusal of a replay and the land row beside the existing adoption rules.

## Surface

surface: 2 cases added, 1 case rewritten, 1 case extended, 4 mutations changed — `tools/look.sh 'wip: \$slug|adopt-item: the branch|replaying|refuse-base-ahead' --path tools/loop` → `LOOK: 11 matches in 7 files`; `tools/look.sh 'aReplayThatWouldAdvanceTheBaseIsRefused|aWipCommitIsNeverAdopted' --path tools/loop` → `LOOK: 8 matches in 6 files`.

## What changes

1. **`tools/loop/worktree.sh`** — `cmd_adopt_item` refuses a branch whose commits carry `Loop-Interrupted:` before
   anything moves (`:1010`), and refuses a branch the base cannot fast-forward instead of replaying its commits
   (`:1046`); `restore_marked_paths` and the cherry-pick replay block are removed as obsolete.
2. **`tools/loop/report.sh`** — the action list names a base branch ahead of its remote as a land action
   (`:1203-1209`): `land <base> onto origin/<base>` with the publish command, read from the recorded stop reason.
3. **`tools/loop/tests/cases/land.sh`**, **`tools/loop/tests/cases/run-9.sh`**,
   **`tools/loop/tests/loop-case-index.sh`** — the three land cases and the report assertion, with the new cases
   declared and indexed.
4. **`tools/loop/tests/loop-mutations.sh`** — mutation `1672.1` (for the removed replay restoration) replaced by
   `1788.1`–`1788.3` for the two refusals and the report land row.
5. **`tools/loop/layout.tsv`** — bounds raised for the grown files with their reasons.
6. **`guidelines/Backlog.recipes.md` section 7d** — states that the run never creates the base-ahead state it refuses and
   that a `Loop-Interrupted:` commit is not an answer.
7. **`openspec/changes/fix-a-replay-never-advances-the-base/**`** — this change and its evidence.
8. **`openspec/specs/agent-issue-loop/spec.md`** — removes the orphan duplicate requirement heading that made the
   archive rebuild invalid.

## Impact

None on the Android app, its modules or its resources. The change is additive to the loop engine's refusal rules and
changes no successful adoption or landing path.

## Rollback

Revert the commit of this change; the loop returns to cherry-picking a divergent branch and accepting a
`Loop-Interrupted:` commit, with the base-ahead deadlock as before.
