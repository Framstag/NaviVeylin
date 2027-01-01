# Design — a change the base carries is the plan the item works

## Root cause

`tools/loop/worktree.sh:266` (`copy_named_change`) treated "the base already holds this change directory" as a
refusal, so `start-item` ended that item before a branch existed. The run's own arm for that refusal
(`tools/loop/worktree-arm.sh:52`) recorded the item `settled`, because a base-carried plan had always meant "this
landed already". The consequence the item names is the other state: a plan the tree does not hold is refused by
`tools/loop/prescreen.sh:906`, no phase of the engine creates it, and the item is offered to no run again.

## The single fix

`copy_named_change` returns 0 with a note when `gitw cat-file -e "HEAD:$rel"` succeeds. The worktree is cut from that
same HEAD, so the plan is already in the tree the worker gets; the copy-in exists for a change that lives only in the
project tree until its first commit (issue #1455) and has nothing to do here. Nothing is written over the base's copy.

## Blast radius

- The producer: `tools/loop/worktree.sh` (`copy_named_change`).
- Its cases: `tools/loop/tests/cases/worktree.sh` (new case), `tools/loop/tests/cases/run-10.sh` (the #1772 case
  rewritten, its sibling extended).
- The bookkeeping the delta owes: `tools/loop/tests/loop-case-index.sh` (one arm), `tools/loop/tests/loop-mutations.sh`
  (record 1772.1 repointed at the new guard so it mutates text that exists), `tools/loop/layout.tsv` (the two case
  files' bounds, with the reason beside each number).
- The guideline paragraph that stated the old rule: `guidelines/BacklogWorkflow.md` §6.

## Why the alternatives were eliminated

- **Reading the base's copy out into the working tree and copying it back** — the same bytes, a second write, and the
  tree's copy would be overwritten, which is the rule the old refusal existed to keep.
- **Detecting the base-carried change in `worktree-arm.sh` and starting the item without the copy-in** — it leaves
  `start-item` refusing on its own terms, so the case that runs `start-item` directly still meets the dead end, and
  the engine keeps two owners of one rule.
- **The item's other arm (an absent change, with the run writing the plan from the item's own `**What changes**`
  list)** — a second, larger change: it writes a plan no person authorised, and this item's attempt was handed the
  base-carries arm. It stays open in the item and is named in "Left in place" below.

## Left in place, and why

`tools/loop/worktree-arm.sh:52` (`skip_item_whose_change_landed`) is now unreachable: no refusal in `start-item`
carries the text it parses. It is left where it stands rather than deleted, because deleting it would narrow an engine
file this delta has no other reason to touch and would move the bound its own row records; the mutation record 1772.1
says so at the record that would have covered it.

## Rollback

Restore `tools/loop/worktree.sh`'s refusal arm; the cases fail with the sentence the red log carries, and every other
file of the delta is inert without it.
