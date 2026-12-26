# Design — one ref read for every branch question in the pass

## The root cause

Two helpers ask git which `fix/issue-N-*` branches an item has, and each runs its own `git for-each-ref` in
the per-item block:

- `previous_attempt_branch_of` (`tools/loop/prescreen.sh:278`), called at `:898`;
- `begun_branch_of` (`tools/loop/prescreen.sh:300`), called at `:1069`.

Both ask the same question of the same namespace. `for-each-ref` lists the refs sorted by refname, so a single
read of `refs/heads/fix/issue-*` filtered by the item's prefix answers exactly what each per-item read
answered. The cost is one `git for-each-ref` process per helper per candidate — two per candidate — while the
branch rule the helpers serve changes nothing between candidates.

The item's `Where the waste is` paragraph claims the read is made before the exclusion clauses, so a held or
awaiting item pays it too. That is not what the tree does: `:1069` guards the call with
`[ "$verdict" = "$queued_verdict" ]`, and the hold and decision clauses (`:1008-1017`) set the verdict before
it. The one class that does pay and is not offered is the epic-stalled container the jq rank reclassifies at
`:1130-1150`. The fix the item owns — a single `for-each-ref` for all `fix/issue-*` refs — removes the
per-candidate cost for every caller, offered or not, so the premise does not have to be true for the fix to be
right.

## The single fix

Read the namespace once, before the item block (`tools/loop/prescreen.sh:270`), into `fix_refs`, and have both
helpers iterate that list with a `case ... fix/issue-"$1"-*` prefix test instead of spawning git. The begun
rank still asks `worktree.sh branch-state` once per branch it examines — that read is the branch rule's own and
is what this item prices per candidate — and the ref read stops being repeated.

## Blast radius

The helpers return the same branch, in the same order, for the same inputs; only where the ref list comes from
changes. No queue order, verdict, label or state is touched. Rollback is the revert of the two helper bodies
and the one read.

## Alternatives the evidence eliminated

- **A second rank pass over the offered set.** The item offers it ("one pass over the queue the rank orders").
  Eliminated: the offered set is already `verdict == queued` at `:1069`, the only later exclusion is the
  epic-stalled reclassification, and a second jq rank pass would cost more than the process it saves.

## The route

`LOOP-ROUTE: guidelines/Backlog.recipes.md §7b` — the section that owns the queue's rank and its cost.
