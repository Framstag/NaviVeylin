# Design: fix-a-landing-claim-is-read-against-the-remote

## Root cause

`tools/issues/close.sh` read the closure's commit against the branch name the profile declares (`main`) resolved as
a local branch, so `git merge-base --is-ancestor` answered yes for any commit this working copy held — including the
ones `adopt-item`'s fast-forward put on the local base and nothing ever pushed (#1788). The loop's own pre-check
(`tools/loop/lib.sh:696`, `loop_landed_on_base`) read the same local branch, so both halves of the claim agreed with
each other and disagreed with the remote.

## The base red this change also pays

`tools/check-doc-values.sh` refuses this tree on its own, before any hunk of this change:
`LOOP-CHILD-TURNS-MAX: worker-tail prose 65 config 120` — `guidelines/Backlog.recipes.md:690` states 65 while
`tools/loop/loop.conf:298` records 120, the value base commit `599ef7ac6` raised it to without moving the prose. The
gate's scope map always runs that step, and the gate cannot subtract it as base-red while no clean tree stands at the
base, so the row is brought to 120 here with the raise's own reason. Blast radius: one table row in one guideline, no
code, no case — `tools/tests/check-doc-values-selftest.sh`'s `values#proseMatchesTheProfile` is the case that guards
it. Rollback: revert the row; the checker returns to the base's red. It introduces no capability:
`openspec/specs/documentation-ownership/spec.md` already requires a documented bound to state the profile's value.

## The single fix

One resolution of "the ref a landing claim is read against", stated once per engine (the issue tooling and the loop
cannot share a function without the engine crossing into the other — `tools/check-portability.sh`):

- `tools/issues/close.sh` — `origin/<baseBranch>` where `refs/remotes/origin/<baseBranch>` resolves, the local branch
  otherwise; the same `${base_name}^{commit}` and `merge-base --is-ancestor` follow. The refusal names the ref read,
  and where that ref is `origin/<base>` it asks for a push rather than an adopt.
- `tools/loop/lib.sh` — `loop_landed_base_ref` returns that ref; `loop_landed_on_base` reads it; `labels.sh` names it
  in its refusal so a refused closure still writes nothing (#715).

Alternatives the evidence eliminated:

- **Refuse when the base is ahead of its remote as a separate check.** That is the same predicate one step later: a
  commit the remote lacks is exactly what makes the closure's claim false, and the ancestor test already answers it.
  A second check would have to agree with the first forever; this change adds none.
- **Fix `close.sh` alone.** Eliminated by the loop: `labels.sh` writes the settled state between its own check and
  the closure, so a tighter `close.sh` alone leaves the item settled on a fix the remote lacks — the state #715
  exists to prevent.
- **Change `loop_base_ref`.** Eliminated: `state.sh`, `worktree.sh`, `run.sh` and `loop-clean.sh` read it for the
  branch a worktree merges into and a run advances, which is the local branch by definition. Only the landed claim
  needs the remote's ref, so only that question gets a new answer.

## Blast radius

- Every closure that names a commit now reads the remote's base where the tree carries one. A commit on the local
  base alone refuses with `not-on-base` and writes nothing — the item stays open and carries the state it had.
- A tree with no remote-tracking ref for the base (`git init` fixtures, a repository that was never cloned) keeps
  today's behaviour byte for byte: `close#refusesAClosureTheBaseDoesNotCarry` and
  `labels#closeRefusesACommitTheBaseDoesNotCarry` pass unchanged.
- The run's own closures: with `--push no` the landing is local, so the closure now refuses and the run records the
  item blocked until the base is published. Named in `proposal.md`; not repaired here, because publishing the base
  is #1788's decision, not this item's.

## Rollback

Revert the two engine hunks and their two deltas; the cases are red again and the tracker is where it was. No state
file, no migration, no tracker write is involved.

## Route

- **Owning guideline**: `guidelines/Backlog.md §4` — I4, "closure is the only terminal state and carries evidence".
- **Why no guideline edit is owed**: no guideline states which ref a closure's evidence is read against. The path map
  (`tools/doc-routes.json`, `tools/**` → `BacklogTooling.md §9`) derives the check registry's section, and §9 states
  rows, bounds and outcomes — not this claim. The invariant I4 is mechanism-free and stays true as written.
