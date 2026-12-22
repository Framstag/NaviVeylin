# Design — a replay refusal sets the kept branch aside

## Root cause

One mechanism: `adopt_finished_exclusions` records an adoption refusal only when
`worktree.sh branch-state` answers `adoptable` (`tools/loop/leftovers.sh:205-207` on base
`a4f676c0276b66cc2ffd2b05f81bb3b60cc06f76`), and a branch whose commits conflict on replay onto the base reads
`diverged` (`tools/loop/worktree.sh:760-765`). So the refusal arm reaches neither a record nor the
`worktree.sh set-aside` verb the pre-screen already uses (`tools/loop/prescreen.sh:816`): the branch keeps its
`fix/issue-<N>-…` name, `previous_attempt_branch_of` finds it again (`tools/loop/prescreen.sh:249-264`), the
next start replays the same commits, meets the same conflict at `tools/loop/worktree.sh:961-963`, and
escalates the item again.

## The single fix

In `tools/loop/leftovers.sh`'s `adopt_finished_exclusions`:

- declare `leftover` local beside `attempt_state`;
- after `attempt_state` is read, when `$adoption_refusal` matches `*replaying*`, set the branch aside with
  `worktree.sh set-aside "$issue" "$branch"` and keep the returned leftover name (empty when the rename is
  refused);
- keep the existing `[ "$attempt_state" = adoptable ] || continue` behaviour for every other refusal, but
  also continue past it when the replay refusal set the branch aside;
- append the leftover name and the replay refusal to the reason handed to `loop_state adoption-refused`, so
  the recorded text names the replay and the kept branch, not only the merge conflict.

The line `loop_state adoption-refused "$issue" --reason "$adoption_refusal"` stays at its site so mutation
`86.1` in `tools/loop/tests/loop-mutations.sh` still matches it, and a refused rename (another worktree on the
branch) yields no leftover name, so a set-aside that did not happen still does not read as one that did.

## Blast radius

Only `tools/loop/leftovers.sh`'s refusal arm changes. `worktree.sh set-aside` already exists and keeps every
commit under `loop/leftover/<issue>-<slug>-<utc>`, a namespace `previous_attempt_branch_of` does not enumerate
and `loop-clean.sh` sweeps only when its patches are already in the base. The merge itself, the closure, the
pre-screen's question and the branch's commit content are unchanged. The new case adds one case to the `land`
group and one row to the case index; the guideline paragraph at `Backlog.recipes.md` section "Refusals, records and the landing" and the shipped spec
requirement are updated in the same change, and the two test rows in `layout.tsv` are raised for the extra
lines.

## Alternatives eliminated by the evidence

- **Record the refusal without renaming the branch.** Eliminated by the observed measurement: the pre-screen
  only enumerates `refs/heads/fix/issue-$1-*` (`tools/loop/prescreen.sh:263`), so a branch left at that name is
  offered again on the next start and replays the same conflicting commits. Recording the mechanism alone
  does not stop the repeat.
- **Delete the branch.** Eliminated by the project's rule that a set-aside keeps its commits
  (`tools/loop/worktree.sh:818-819`) and the issue's "branch's content does not change"; a conflicting
  branch may hold the only copy of its work.
- **Change `branch-state` to call a conflicting branch something other than `diverged`.** Eliminated because
  `diverged` is the pre-screen's own decision shape for the owner (`tools/loop/tests/cases/prescreen.sh:1232-1263`);
  redefining it would change what the owner is asked, which the issue explicitly does not change.

## Rollback

Revert the edits to `tools/loop/leftovers.sh`, the case and its index row, the mutation row, the layout bounds,
the guideline paragraph and the spec delta. Any `loop/leftover/` branch a run created is a kept ref; reverting
does not remove it, and the existing `loop-clean.sh` sweep handles it once its patches are in the base.
