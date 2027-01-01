# Proposal — a change the base carries is the plan the item works

- LOOP-ROUTE: guidelines/BacklogWorkflow.md §6

## Why

**Root cause.** `tools/loop/worktree.sh:266` (`copy_named_change`) refused with exit 5 whenever `HEAD:<rel>` already
held the change the item names, so `start-item` could never begin an item whose plan the base carries; the run read
that refusal as the item's work having already landed (`tools/loop/worktree-arm.sh:52`) and recorded the item
`settled`. An item in the other state — the directory absent from the tree, which `tools/loop/prescreen.sh:906`
refuses as `change-unreadable` — is excluded at every pass, and nothing in the engine writes the missing plan. The two
states either side of "the plan is in the working tree" were therefore both dead ends (issue #1873).

**Evidence, verified against the tree.** The red case `worktree#aChangeTheBaseCarriesIsUsedAsItStands`, with
`tools/loop/worktree.sh` restored from the base, fails with `start-item refused a change the base carries, which is the
dead end #1873 names` — `evidence/red-case-on-base.log`, `loop-selftest: 1 of 1 cases failed`, taken
2027-01-01T01:12Z. With the fix it passes; the two run cases that read the rule pass with it — `evidence/after-change.log`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md`, requirement "A change the item names is
handed to its worktree", owns the copy-in contract; `guidelines/BacklogWorkflow.md` §6 "How an item becomes work"
carries the paragraph this change rewrites.

**Surface counted before the plan.** `tools/look.sh 'the base already carries' --path tools` prints
`LOOK: 19 matches in 10 files`. The delta touches the producer (`tools/loop/worktree.sh`), its two cases
(`tools/loop/tests/cases/worktree.sh`, `tools/loop/tests/cases/run-10.sh`), the case index, the mutation record and the
guideline paragraph.

## What changes

- `tools/loop/worktree.sh` — `copy_named_change` notes that the base already carries the plan and returns 0: the
  worktree is cut from that same base, so there is nothing to copy and nothing to refuse.
- `tools/loop/tests/cases/worktree.sh` — `worktree#aChangeTheBaseCarriesIsUsedAsItStands` asserts the start succeeds,
  says where the plan came from, and that the tree's copy is never written over the base's.
- `tools/loop/tests/cases/run-10.sh` — the #1772 case is rewritten from `…IsSkippedNotStopped` to
  `…IsWorkedNotSkipped`; the other half of that case (`…IsNotOverwrittenFromTheTree`) keeps its subject and gains the
  line that would expose a copy over the base's version.
- `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`, `tools/loop/layout.tsv` — the one arm
  for the new case, record 1772.1 repointed at the new guard, and the raised bound with its reason.
- `guidelines/BacklogWorkflow.md` §6 — the paragraph states the rule the code now keeps.

## Impact

Engine code, its cases and one guideline paragraph. Nothing is removed from the refusal contract: a change the tree
does not hold still refuses the item, and a change whose directory is archived still settles it.
