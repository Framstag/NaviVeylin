# Design — a round that answered nothing leaves a clean tree

## Root cause

One arm, one missing pair of calls. The arm that ends on a change child whose answer carries no line the run reads
(`tools/loop/run.sh:1636`) reads the tree at the base, unpicks the item, and then spends the recorded retry
(`tools/loop/run.sh:1678`) or stops the run (`tools/loop/run.sh:1680`). Nothing between the child's end and those two
lines writes the round's own work down or clears it: `keep_leftovers` has one caller in the run's own stream
(`tools/loop/child.sh:653`, the arm that ends a child the run **killed**), and `discard_kept_worktree` is reached only
by the two start-time refusals (`tools/loop/run.sh:574`, `tools/loop/worktree-arm.sh:201`). So a round the run did not
kill leaves its staged work in the kept worktree, and the next start refuses it — which is the six staged paths of
2026-12-06 and the chain that refused to start anything from 11:28 until a person reset the tree.

## The single fix

`tools/loop/run.sh:1648` — at the top of that arm, before either the retry or the stop:

```
answer_empty_leftovers=$(git -C "$worktree" status --porcelain 2>/dev/null)
if [ -n "$answer_empty_leftovers" ]; then
  own_leftovers_of "$issue" || {
    keep_leftovers "$issue"
    [ -z "$leftover_patch" ] || own_leftovers="$own_leftovers$issue "
  }
  if ! discard_kept_worktree answer-empty-discard "$answer_empty_leftovers"; then
    stop_run "…"; break
  fi
fi
```

Four properties, each of them a rule the tree already carries rather than a new one:

- **Nothing is discarded unrecorded** (#308): `keep_leftovers` writes the tracked diff against `HEAD` — staged and
  unstaged, which is what a refused `end-item` leaves — and every untracked file, to
  `<item dir>/leftover-from-killed-run.patch` first.
- **A record is written once** (#664): `own_leftovers_of` is the guard `tools/loop/worktree-arm.sh:201` already uses,
  so a patch this run wrote is not replaced by a header and a residual.
- **The tree is cleaned by the one repair there is**: `discard_kept_worktree` — `reset --hard`, `clean -qfd`, the
  submodule checkout and the write-bit repair — with the label `answer-empty-discard` and the caller's own paths.
- **A repair that cannot make the tree clean says so** (#1152): `reset-cannot-discard` is emitted by the repair
  itself, and the arm stops there rather than retrying into the paths it printed.

## What is deliberately not changed

- **The refusal for a foreign tree.** Work no patch records is still a refusal, which is what #271 and #664 settle.
- **The retry's own shape.** The recorded retry is still one entry of `LOOP_RETRY_MAX`, spent once per class, at the
  same place; this change only decides what the tree looks like when it is spent.
- **The arm that ends a child the run killed** (`tools/loop/child.sh:653`) and the two start-time refusals. They
  keep their own paths; a fifth copy of "record, then discard" is a second rule.
- **A mid-run start refusal** (`tools/loop/worktree-arm.sh:161`) still has no reset path, and a run killed between the
  child's end and this arm still hands its tree on. Both are the item's own stated bounds.

## Blast radius

One arm of `tools/loop/run.sh` (+20 lines), one case in `tools/loop/tests/cases/run-8.sh`, its row in
`tools/loop/tests/loop-case-index.sh`, one mutation record, and one paragraph of `guidelines/Backlog.recipes.md` §7d.
The engine's own bounds hold: `tools/loop/layout.tsv` records 3497 lines for `run.sh` (2741 now) and 1393 for
`run-8.sh` (1160 now).

The arm is entered by every silent change child, so the two ways this can be felt are the two the fix is about:
a retried start now meets a clean tree, and a stop on the second silence leaves the next run a tree it accepts. The
one cost added is a `git status --porcelain` and, when there is dirt, one `diff` plus a `reset --hard`/`clean -qfd` in
a worktree the run is about to start another child in.

## Alternatives the evidence eliminated

- **Retry from the start pre-flight instead** (the item's option 2): the start recognises the item it is about to
  start and accepts the dirt. It leaves the apply-then-start shape that produced this instance, and it makes every
  later start read an item's work as its own — the refusal #271/#664 exists to keep.
- **No retry at all for an item whose round answered nothing** (the item's option 3): cheapest, but it ends items
  earlier and spends no second attempt to learn nothing, and it does not touch the dirt either.
- **Keeping the tree and handing it to the retry as the tree itself** (the current prompt's own words, "the work that
  process left is the tree itself, uncommitted"): it is what makes the retried child start over work the run cannot
  vouch for, and it is the state the next start refuses. The #970 retry still renders that prompt — it is composed
  before this arm is reached — so this change clears the tree at the arm and not at the composition.

## Rollback

Revert the hunk in `tools/loop/run.sh` and the case, its index row and the mutation record with it: the arm then
leaves the tree exactly as the child left it, which is the behaviour of the base this change starts from. Nothing
else reads `answer_empty_leftovers`, and no other arm's behaviour changes.
